class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.arabic,
    this.error = false,
  });

  final String text;
  final bool isUser;
  final bool arabic;
  final bool error;
}
