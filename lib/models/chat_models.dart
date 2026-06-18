/// Collection: chat_threads
class ChatThread {
  final String id;
  final String customerUserId;
  final String providerUserId;
  final String? bookingId;
  DateTime lastMessageAt;
  String lastMessagePreview;

  ChatThread({
    required this.id,
    required this.customerUserId,
    required this.providerUserId,
    this.bookingId,
    required this.lastMessageAt,
    this.lastMessagePreview = '',
  });

  String otherUserId(String me) =>
      me == customerUserId ? providerUserId : customerUserId;
}

/// Collection: chat_messages
class ChatMessage {
  final String id;
  final String threadId;
  final String senderUserId;
  final String text;
  final DateTime at;
  bool read;
  bool flaggedByAi;
  String? aiFlagReason;

  ChatMessage({
    required this.id,
    required this.threadId,
    required this.senderUserId,
    required this.text,
    required this.at,
    this.read = false,
    this.flaggedByAi = false,
    this.aiFlagReason,
  });
}
