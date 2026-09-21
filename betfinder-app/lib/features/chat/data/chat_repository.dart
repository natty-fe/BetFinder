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

  static final Map<String, ChatConversation> _demoConversations = {};
  static final Map<String, List<ChatMessage>> _demoMessages = {};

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
          properties(title, contact_name),
          buyer:profiles!chat_conversations_buyer_id_fkey(full_name),
          owner:profiles!chat_conversations_owner_id_fkey(full_name)
          ''',
          )
          .or('buyer_id.eq.$userId,owner_id.eq.$userId')
          .order('last_message_at', ascending: false);

      return [
        ..._demoConversationsFor(userId),
        ...rows.map((row) => _conversationFromRow(Map<String, dynamic>.from(row as Map), userId)),
      ];
    } on PostgrestException {
      return _demoConversationsFor(userId, seedIfEmpty: true);
    }
  }

  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    if (_isDemoConversation(conversationId)) {
      return List.unmodifiable(_demoMessages[conversationId] ?? const []);
    }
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
        ownerId == null ||
        ownerId.isEmpty ||
        !_looksLikeUuid(propertyId) ||
        !_looksLikeUuid(ownerId)) {
      return _startDemoConversation(
        userId: userId,
        propertyId: propertyId,
        ownerId: ownerId,
        propertyTitle: propertyTitle,
      );
    }
    if (ownerId == userId) {
      throw const ChatUnavailableException('This is your listing, so there is no owner chat to start.');
    }

    final existing = await _client
        .from('chat_conversations')
        .select('id')
        .eq('property_id', propertyId)
        .eq('buyer_id', userId)
        .eq('owner_id', ownerId)
        .maybeSingle();

    if (existing != null) return existing['id'] as String;

    final inserted = await _client
        .from('chat_conversations')
        .insert({
          'property_id': propertyId,
          'buyer_id': userId,
          'owner_id': ownerId,
          'last_message': 'Started a chat about $propertyTitle',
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
    if (_isDemoConversation(conversationId)) {
      _sendDemoMessage(
        userId: userId,
        conversationId: conversationId,
        body: body,
      );
      return;
    }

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
    if (_isDemoConversation(conversationId)) {
      _sendDemoMessage(
        userId: userId,
        conversationId: conversationId,
        body: 'Photo',
        attachmentName: fileName,
        attachmentBytes: bytes,
      );
      return;
    }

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

  List<ChatConversation> _demoConversationsFor(String userId, {bool seedIfEmpty = false}) {
    final conversations = _demoConversations.values
        .where((conversation) => conversation.id.contains(userId))
        .toList()
      ..sort((a, b) {
        final left = a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final right = b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return right.compareTo(left);
      });
    if (conversations.isEmpty && seedIfEmpty) {
      final id = _startDemoConversation(
        userId: userId,
        propertyId: 'demo-welcome',
        ownerId: 'demo-owner',
        propertyTitle: 'Modern 2BR Apartment, Bole',
      );
      return [_demoConversations[id]!];
    }
    return conversations;
  }

  String _startDemoConversation({
    required String userId,
    required String? propertyId,
    required String? ownerId,
    required String propertyTitle,
  }) {
    final safePropertyId = propertyId == null || propertyId.isEmpty ? 'demo-property' : propertyId;
    final id = 'demo-$userId-$safePropertyId';
    final now = DateTime.now();
    _demoConversations.putIfAbsent(
      id,
      () => ChatConversation(
        id: id,
        propertyId: safePropertyId,
        propertyTitle: propertyTitle,
        participantName: 'Demo landlord',
        participantId: 'demo-owner:${ownerId ?? safePropertyId}',
        lastMessage: 'Hi, I can answer questions about $propertyTitle.',
        lastMessageAt: now,
        isOnline: true,
        phoneNumber: '+251911234567',
      ),
    );
    _demoMessages.putIfAbsent(
      id,
      () => [
        ChatMessage(
          id: 'demo-message-$now',
          conversationId: id,
          senderId: 'demo-owner',
          text: 'Hi, I can answer questions about $propertyTitle.',
          createdAt: now,
          isMine: false,
        ),
      ],
    );
    return id;
  }

  void _sendDemoMessage({
    required String userId,
    required String conversationId,
    required String body,
    String? attachmentName,
    Uint8List? attachmentBytes,
  }) {
    final now = DateTime.now();
    final messages = _demoMessages.putIfAbsent(conversationId, () => []);
    messages.add(
      ChatMessage(
        id: 'demo-message-${now.microsecondsSinceEpoch}',
        conversationId: conversationId,
        senderId: userId,
        text: body,
        createdAt: now,
        isMine: true,
        attachmentName: attachmentName,
        attachmentBytes: attachmentBytes,
      ),
    );
    final existing = _demoConversations[conversationId];
    if (existing != null) {
      _demoConversations[conversationId] = ChatConversation(
        id: existing.id,
        propertyId: existing.propertyId,
        propertyTitle: existing.propertyTitle,
        participantName: existing.participantName,
        participantId: existing.participantId,
        lastMessage: body,
        lastMessageAt: now,
        isOnline: existing.isOnline,
        phoneNumber: existing.phoneNumber,
      );
    }
  }

  bool _isDemoConversation(String conversationId) {
    return conversationId.startsWith('demo-');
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
