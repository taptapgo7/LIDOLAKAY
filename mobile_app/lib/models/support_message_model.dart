class SupportMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String roomUserId;
  final String content;
  final String? attachmentUrl;
  final bool isFromAdmin;
  final DateTime createdAt;

  SupportMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.roomUserId,
    required this.content,
    this.attachmentUrl,
    required this.isFromAdmin,
    required this.createdAt,
  });

  factory SupportMessageModel.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'] as Map<String, dynamic>?;
    final fullName = sender?['fullName']?.toString().trim() ?? '';
    final username = sender?['username']?.toString().trim() ?? '';
    final resolvedSenderName = fullName.isNotEmpty
        ? fullName
        : (username.isNotEmpty ? username : 'Ajan Sipò Lido Lakay');

    final rawContent = json['content']?.toString() ?? '';
    String? extractedUrl;
    String cleanText = rawContent;

    if (rawContent.startsWith('[FILE:')) {
      final endIdx = rawContent.indexOf(']');
      if (endIdx > 6) {
        extractedUrl = rawContent.substring(6, endIdx).trim();
        cleanText = rawContent.substring(endIdx + 1).trim();
      }
    }

    return SupportMessageModel(
      id: json['id']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      senderName: resolvedSenderName,
      roomUserId: json['roomUserId']?.toString() ?? '',
      content: cleanText,
      attachmentUrl: extractedUrl,
      isFromAdmin: json['isFromAdmin'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}