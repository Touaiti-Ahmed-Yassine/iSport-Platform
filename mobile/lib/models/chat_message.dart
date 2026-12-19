/// Represents a chat message in an event conversation (US-34).
/// ASSUMPTION - confirm with Amine (US-19/US-20/US-21): exact JSON field names.
class ChatMessage {
  final int id;
  final int eventId;
  final int? senderId;
  final String senderLogin;
  final String content;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.eventId,
    this.senderId,
    required this.senderLogin,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      eventId: (json['eventId'] as num?)?.toInt() ?? 0,
      senderId: (json['senderId'] as num?)?.toInt(),
      senderLogin: (json['senderLogin'] as String?) ?? 'Utilisateur',
      content: (json['content'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
