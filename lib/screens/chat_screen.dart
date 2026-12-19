import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../services/app_i18n.dart';
import '../services/app_settings_controller.dart';
import '../services/chatbot_service.dart';
import '../theme/app_colors.dart';
import '../navigation/app_transitions.dart';


Future<void> openHostelChatbot(BuildContext context) {
  return Navigator.of(context).push(
    AppTransitions.fadeSlideSheet(
      const ChatScreen(),
      routeName: '/chatbot',
    ),
  );
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.service});

  final ChatbotService? service;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final ChatbotService _service;
  final _messages = <ChatMessage>[];
  bool _thinking = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ChatbotService();
    final arabic = AppSettingsController.instance.isArabic;
    _messages.add(
      ChatMessage(
        text: arabic
            ? 'مرحباً! أنا مساعد محفظة الطالب السكني. اسألني عن ميزات التطبيق.'
            : "Hello! I'm the Hostel Student Wallet assistant. Ask me about the app's features.",
        isUser: false,
        arabic: arabic,
      ),
    );
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<String> get _chips {
    if (AppSettingsController.instance.isArabic) {
      return const [
        'كيف أضيف مصروف؟',
        'كيف أحدد ميزانية؟',
        'كيف أدير الإشعارات؟',
        'كيف أسجّل الدخول؟',
      ];
    }
    return const [
      'How do I add an expense?',
      'How do I set a budget?',
      'How can I manage notifications?',
      'How do I log in?',
    ];
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _thinking) return;
    _input.clear();
    final arabic = questionIsArabic(text);
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true, arabic: arabic));
      _thinking = true;
    });
    _jump();
    String reply;
    var error = false;
    try {
      reply = await _service.answer(text);
    } catch (_) {
      error = true;
      reply = arabic
          ? 'تعذر تحميل الإجابة. حاول مرة أخرى.'
          : 'Could not load an answer. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _thinking = false;
      _messages.add(
        ChatMessage(
          text: reply,
          isUser: false,
          arabic: questionIsArabic(reply) || arabic,
          error: error,
        ),
      );
    });
    _jump();
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 72,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final arabicUi = AppSettingsController.instance.isArabic;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          children: [
            Text(AppI18n.t(context, en: 'AI Assistant', ar: 'المساعد الذكي')),
            Text(
              AppI18n.t(
                context,
                en: 'Hostel Student Wallet',
                ar: 'محفظة الطالب السكني',
              ),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.homeAccent,
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: CircleAvatar(
              backgroundColor: Color(0xFFDFF6E8),
              child: Icon(Icons.smart_toy_rounded, color: AppColors.homeAccent),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              itemCount: _messages.length + (_thinking ? 1 : 0),
              itemBuilder: (context, index) {
                if (_thinking && index == _messages.length) {
                  return const _TypingBubble();
                }
                return _Bubble(message: _messages[index]);
              },
            ),
          ),
          if (_messages.length <= 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final q in _chips)
                    ActionChip(
                      label: Text(q, style: const TextStyle(fontSize: 12)),
                      backgroundColor: const Color(0xFFE7F6EC),
                      side: BorderSide.none,
                      onPressed: () => _send(q),
                    ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      textDirection:
                          arabicUi ? TextDirection.rtl : TextDirection.ltr,
                      decoration: InputDecoration(
                        hintText: AppI18n.t(
                          context,
                          en: 'Ask about the app…',
                          ar: 'اسأل عن التطبيق…',
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      onSubmitted: _send,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: const Color(0xFF27AE60),
                    borderRadius: BorderRadius.circular(16),
                    child: IconButton(
                      onPressed: _thinking ? null : () => _send(_input.text),
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                      tooltip: AppI18n.t(context, en: 'Send', ar: 'إرسال'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final user = message.isUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: user
                ? const Color(0xFFDFF6E8)
                : (message.error
                    ? const Color(0xFF5C2B2B)
                    : const Color(0xFF2B2F33)),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Directionality(
            textDirection:
                message.arabic ? TextDirection.rtl : TextDirection.ltr,
            child: Text(
              message.text,
              textAlign: message.arabic ? TextAlign.right : TextAlign.left,
              style: TextStyle(
                color: user ? const Color(0xFF1B2B24) : Colors.white,
                fontSize: 15,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF2B2F33),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
