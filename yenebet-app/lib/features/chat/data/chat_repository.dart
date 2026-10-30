import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/chat_models.dart';

class ChatUnavailableException implements Exception {
  final String message;

  const ChatUnavailableException(this.message);

  @override
  String toString() => message;
}

class ChatRepository {
  final SupabaseClient _client;

  const ChatRepository(this._client);

  Stream<List<ChatConversation>> watchConversations() async* {
    yield await fetchConversations();
    await for (final _ in Stream<void>.periodic(const Duration(seconds: 2))) {
      yield await fetchConversations();
    }
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) async* {
    yield await fetchMessages(conversationId);
    await for (final _ in Stream<void>.periodic(const Duration(seconds: 2))) {
      yield await fetchMessages(conversationId);
    }
  }

  Future<List<ChatConversation>> fetchConversations() async {
    final userId = _currentUserId();
    try {
      final rows = await _client
          .from('chat_conversations')
          .select(
            '''
          id,
          property_id,
          buyer_id,
          owner_id,
          last_message,
          last_message_at,
          created_at,
          properties(title, contact_name, contact_phone)
          ''',
          )
          .or('buyer_id.eq.$userId,owner_id.eq.$userId')
          .order('last_message_at', ascending: false);

      // Names and phones of the people you chat with come from a view that shows only those two fields.
      final maps = rows.map((row) => Map<String, dynamic>.from(row as Map)).toList();
      final ids = {for (final row in maps) ...[row['buyer_id'] as String, row['owner_id'] as String]}.toList();
      final people = <String, Map<String, dynamic>>{};
      if (ids.isNotEmpty) {
        final found = await _client.from('chat_participant_profiles').select('id, full_name, phone_number').inFilter('id', ids);
        for (final p in found) {
          final person = Map<String, dynamic>.from(p as Map);
          people[person['id'] as String] = person;
        }
      }
      return maps.map((row) {
        row['buyer'] = people[row['buyer_id']];
        row['owner'] = people[row['owner_id']];
        return _conversationFromRow(row, userId);
      }).toList();
    } on PostgrestException {
      throw const ChatUnavailableException('Chat tables are not available yet. Apply the chat migration in Supabase.');
    }
  }

  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final userId = _currentUserId();
    final rows = await _client
        .from('chat_messages')
        .select('id, conversation_id, sender_id, body, created_at')
        .eq('conversation_id', conversationId)
        .order('created_at');

    return rows.map((row) => _messageFromRow(Map<String, dynamic>.from(row as Map), userId)).toList();
  }

  Future<String> startConversation({
    required String? propertyId,
    required String? ownerId,
    required String propertyTitle,
  }) async {
    final userId = _currentUserId();
    if (propertyId == null ||
        propertyId.isEmpty ||
        !_looksLikeUuid(propertyId)) {
      throw const ChatUnavailableException('This listing is not connected to a real landlord account yet.');
    }

    final property = await _client
        .from('properties')
        .select('owner_id, title')
        .eq('id', propertyId)
        .maybeSingle();
    final resolvedOwnerId = (property?['owner_id'] as String?) ?? ownerId;
    final resolvedTitle = (property?['title'] as String?) ?? propertyTitle;

    if (resolvedOwnerId == null || resolvedOwnerId.isEmpty || !_looksLikeUuid(resolvedOwnerId)) {
      throw const ChatUnavailableException('This listing is not connected to a real landlord account yet.');
    }
    if (resolvedOwnerId == userId) {
      throw const ChatUnavailableException('This is your listing, so there is no owner chat to start.');
    }

    final existing = await _client
        .from('chat_conversations')
        .select('id')
        .eq('property_id', propertyId)
        .eq('buyer_id', userId)
        .eq('owner_id', resolvedOwnerId)
        .maybeSingle();

    if (existing != null) return existing['id'] as String;

    final inserted = await _client
        .from('chat_conversations')
        .insert({
          'property_id': propertyId,
          'buyer_id': userId,
          'owner_id': resolvedOwnerId,
          'last_message': 'Started a chat about $resolvedTitle',
        })
        .select('id')
        .single();

    return inserted['id'] as String;
  }

  Future<void> sendMessage({
    required String conversationId,
    required String text,
  }) async {
    final userId = _currentUserId();
    final body = text.trim();
    if (body.isEmpty) return;

    await _client.from('chat_messages').insert({
      'conversation_id': conversationId,
      'sender_id': userId,
      'body': body,
    });

    await _client.from('chat_conversations').update({
      'last_message': body,
      'last_message_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', conversationId);
  }

  Future<void> sendAttachment({
    required String conversationId,
    required String fileName,
    required int fileSize,
    Uint8List? bytes,
  }) async {
    final userId = _currentUserId();

    final body = 'Photo attached: $fileName';
    await _client.from('chat_messages').insert({
      'conversation_id': conversationId,
      'sender_id': userId,
      'body': body,
    });

    await _client.from('chat_conversations').update({
      'last_message': body,
      'last_message_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', conversationId);
  }

  String _currentUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const ChatUnavailableException('Please sign in to use chat.');
    }
    return userId;
  }

  bool _looksLikeUuid(String value) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
  }

  ChatConversation _conversationFromRow(Map<String, dynamic> row, String currentUserId) {
    final buyerId = row['buyer_id'] as String;
    final ownerId = row['owner_id'] as String;
    final participantId = currentUserId == buyerId ? ownerId : buyerId;
    final participantProfile = currentUserId == buyerId ? row['owner'] : row['buyer'];
    final property = row['properties'];
    final participantName = _field(participantProfile, 'full_name') ??
        _field(property, 'contact_name') ??
        (currentUserId == buyerId ? 'Property owner' : 'Home seeker');
    final phoneNumber = _field(property, 'contact_phone') ?? _field(participantProfile, 'phone_number');
    final propertyTitle = _field(property, 'title') ?? 'Property conversation';
    final createdAt = _date(row['last_message_at']) ?? _date(row['created_at']);

    return ChatConversation(
      id: row['id'] as String,
      propertyId: row['property_id'] as String?,
      propertyTitle: propertyTitle,
      participantName: participantName,
      participantId: participantId,
      lastMessage: (row['last_message'] as String?) ?? 'No messages yet.',
      lastMessageAt: createdAt,
      phoneNumber: phoneNumber,
      isInquiry: currentUserId == ownerId,
    );
  }

  ChatMessage _messageFromRow(Map<String, dynamic> row, String currentUserId) {
    final senderId = row['sender_id'] as String;
    return ChatMessage(
      id: row['id'] as String,
      conversationId: row['conversation_id'] as String,
      senderId: senderId,
      text: (row['body'] as String?) ?? '',
      createdAt: _date(row['created_at']) ?? DateTime.now(),
      isMine: senderId == currentUserId,
    );
  }

  String? _field(Object? value, String key) {
    if (value is Map && value[key] is String && (value[key] as String).trim().isNotEmpty) {
      return value[key] as String;
    }
    return null;
  }

  DateTime? _date(Object? value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
