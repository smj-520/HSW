import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/admin_models.dart';
import '../services/admin_services.dart';
import '../services/app_i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/responsive_layout.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _feedbackService = FeedbackService();
  List<FeedbackModel> feedbackList = [];
  bool isLoading = true;
  String errorMessage = '';
  String? _replyingId;
  final _reply = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    loadFeedback();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> loadFeedback({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        isLoading = true;
        errorMessage = '';
      });
    }
    try {
      final list = await _feedbackService.loadFeedbackList();
      if (!mounted) return;
      setState(() {
        feedbackList = list;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Could not load feedback. Check Firebase rules.';
      });
    }
  }

  Future<void> sendReply(FeedbackModel item) async {
    if (_sending) return;
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    final adminUid = Firebase.apps.isEmpty
        ? ''
        : (FirebaseAuth.instance.currentUser?.uid ?? '');
    setState(() => _sending = true);
    try {
      await _feedbackService.replyToFeedback(
        feedback: item,
        reply: text,
        adminUid: adminUid,
      );
      _reply.clear();
      _replyingId = null;
      await loadFeedback(showSpinner: false);
      if (!mounted) return;
      setState(() => _sending = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppI18n.t(
              context,
              en: 'Could not send reply. Check Firebase rules.',
              ar: 'تعذر إرسال الرد. تحقق من قواعد Firebase.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(errorMessage, textAlign: TextAlign.center),
        ),
      );
    }
    if (feedbackList.isEmpty) {
      return Center(
        child: Text(
          AppI18n.t(context, en: 'Nothing here yet', ar: 'لا يوجد شيء هنا بعد'),
          style: const TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    return ResponsiveContent(
      child: ListView.builder(
        padding: EdgeInsets.all(
          responsivePagePaddingX(MediaQuery.sizeOf(context).width),
        ),
        itemCount: feedbackList.length,
        itemBuilder: (context, index) {
          final item = feedbackList[index];
          final open = _replyingId == item.id;
          final replied = item.hasReply;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.userName,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      _StatusChip(replied: replied),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.message,
                    style: TextStyle(color: scheme.onSurface, height: 1.3),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${DateFormat('yyyy-MM-dd').format(item.createdAt.toLocal())}  •  ${item.rating}/5',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                  ),
                  if (replied) ...[
                    const SizedBox(height: 10),
                    Text(
                      AppI18n.t(context, en: 'Your reply', ar: 'ردك'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeAccent,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(item.reply!),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _sending
                          ? null
                          : () {
                              setState(() {
                                if (open) {
                                  _replyingId = null;
                                  _reply.clear();
                                } else {
                                  _replyingId = item.id;
                                  _reply.text = item.reply ?? '';
                                }
                              });
                            },
                      icon: const Icon(Icons.reply, size: 18),
                      label: Text(
                        AppI18n.t(context, en: 'Reply', ar: 'رد'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.homeAccent,
                      ),
                    ),
                  ),
                  if (open) ...[
                    TextField(
                      controller: _reply,
                      enabled: !_sending,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: AppI18n.t(
                          context,
                          en: 'Write a reply',
                          ar: 'اكتب ردًا',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: _sending ? null : () => sendReply(item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.homeIncome,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: Text(
                          AppI18n.t(context, en: 'Send Reply', ar: 'إرسال الرد'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.replied});

  final bool replied;

  @override
  Widget build(BuildContext context) {
    final color = replied ? AppColors.homeAccent : const Color(0xFFE0A100);
    final label = replied
        ? AppI18n.t(context, en: 'Replied', ar: 'تم الرد')
        : AppI18n.t(context, en: 'Pending', ar: 'قيد الانتظار');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}
