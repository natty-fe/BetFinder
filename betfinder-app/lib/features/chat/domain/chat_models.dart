import 'dart:typed_data';

class ChatConversation {
  final String id;
  final String? propertyId;
  final String propertyTitle;
  final String participantName;
  final String participantId;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final bool isOnline;
  final String? phoneNumber;
  final bool isInquiry;

  const ChatConversation({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.participantName,
    required this.participantId,
    required this.lastMessage,
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.isOnline = false,
    this.phoneNumber,
    this.isInquiry = false,
  });

  String get timeLabel {
    final value = lastMessageAt;
    if (value == null) return '';
    final now = DateTime.now();
    final local = value.toLocal();
    final difference = now.difference(local);
    if (difference.inMinutes < 1) return 'Now';
    if (difference.inHours < 1) return '${difference.inMinutes}m';
    if (difference.inDays < 1) {
      final hour = local.hour.toString().padLeft(2, '0');
      final minute = local.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    if (difference.inDays == 1) return 'Yesterday';
    return '${local.month}/${local.day}';
  }
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime createdAt;
  final bool isMine;
  final String? attachmentName;
  final Uint8List? attachmentBytes;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.createdAt,
    required this.isMine,
    this.attachmentName,
    this.attachmentBytes,
  });

  String get time {
    final local = createdAt.toLocal();
    final now = DateTime.now();
    final difference = now.difference(local);
    if (difference.inMinutes < 1) return 'Now';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays > 1) return '${local.month}/${local.day}';
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
