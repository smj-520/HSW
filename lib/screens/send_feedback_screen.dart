import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/admin_models.dart';
import '../services/admin_services.dart';
import '../theme/app_colors.dart';
import '../services/user_profile_repository.dart';
import '../services/app_i18n.dart';
import '../widgets/primary_action_button.dart';
import '../widgets/responsive_layout.dart';

class SendFeedbackScreen extends StatefulWidget {
  const SendFeedbackScreen({super.key});

  @override
  State<SendFeedbackScreen> createState() => _SendFeedbackScreenState();
}

class _SendFeedbackScreenState extends State<SendFeedbackScreen> {
  final _message = TextEditingController();
  int rating = 5;
  bool isLoading = false;
  String errorMessage = '';
  List<FeedbackModel> _mine = [];
  bool _loadingMine = true;

  @override
  void initState() {
    super.initState();
    _loadMine();
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _loadMine() async {
    final uid = Firebase.apps.isEmpty
        ? null
        : FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _mine = [];
        _loadingMine = false;
      });
      return;
    }
    try {
      final list = await FeedbackService().loadUserFeedback(uid);
      if (!mounted) return;
      setState(() {
        _mine = list;
        _loadingMine = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMine = false);
    }
  }

  Future<void> sendFeedback() async {
    final text = _message.text.trim();
    if (text.isEmpty) {
      setState(
        () => errorMessage = AppI18n.t(
          context,
          en: 'Please write a message',
          ar: 'يرجى كتابة رسالة',
        ),
      );
      return;
    }
    if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null) {
      setState(() => errorMessage = 'You must be signed in');
      return;
    }
    final user = FirebaseAuth.instance.currentUser!;
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      String userName = user.displayName?.trim() ?? '';
      final profile = await UserProfileRepository().getUserProfile(user.uid);
      final fromProfile = (profile?['displayName'] as String?)?.trim();
      if (fromProfile != null && fromProfile.isNotEmpty) {
        userName = fromProfile;
      }
      if (userName.isEmpty) userName = user.email ?? 'User';

      await FeedbackService().addFeedback(
        uid: user.uid,
        userName: userName,
        message: text,
        rating: rating,
      );
      if (!mounted) return;
      _message.clear();
      setState(() {
        isLoading = false;
        rating = 5;
      });
      await _loadMine();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppI18n.t(context, en: 'Feedback sent', ar: 'تم إرسال الملاحظة'))),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Could not send. Check Firebase rules.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(AppI18n.t(context, en: 'Feedback', ar: 'الملاحظات')),
      ),
      body: ResponsiveContent(
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() => _loadingMine = true);
          await _loadMine();
        },
        child: ListView(
        padding: EdgeInsets.all(responsivePagePaddingX(MediaQuery.sizeOf(context).width).clamp(16, 28)),
        children: [
          Text(AppI18n.t(context, en: 'Rating', ar: 'التقييم')),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  onPressed: isLoading ? null : () => setState(() => rating = star),
                  icon: Icon(
                    star <= rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _message,
            enabled: !isLoading,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: AppI18n.t(context, en: 'Message', ar: 'الرسالة'),
              hintText: AppI18n.t(context, en: 'Tell us what you think', ar: 'أخبرنا برأيك'),
            ),
          ),
          if (errorMessage.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(errorMessage, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 24),
          PrimaryActionButton(
            label: AppI18n.t(context, en: 'Send', ar: 'إرسال'),
            isLoading: isLoading,
            onPressed: isLoading ? null : sendFeedback,
          ),
          const SizedBox(height: 28),
          Text(
            AppI18n.t(context, en: 'My Feedback', ar: 'ملاحظاتي'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (_loadingMine)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_mine.isEmpty)
            Text(
              AppI18n.t(
                context,
                en: 'You have not sent feedback yet',
                ar: 'لم ترسل ملاحظات بعد',
              ),
              style: const TextStyle(color: Colors.grey),
            )
          else
            for (final item in _mine) _MyFeedbackCard(item: item),
        ],
      ),
      ),
      ),
    );
  }
}

class _MyFeedbackCard extends StatelessWidget {
  const _MyFeedbackCard({required this.item});

  final FeedbackModel item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final replied = item.hasReply;
    final statusColor = replied ? AppColors.homeAccent : const Color(0xFFE0A100);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('yyyy-MM-dd').format(item.createdAt.toLocal()),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    replied
                        ? AppI18n.t(context, en: 'Replied', ar: 'تم الرد')
                        : AppI18n.t(context, en: 'Pending', ar: 'قيد الانتظار'),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(item.message, style: const TextStyle(height: 1.3)),
            if (replied) ...[
              const SizedBox(height: 10),
              Text(
                AppI18n.t(context, en: 'Admin reply', ar: 'رد المسؤول'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeAccent,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(item.reply!),
            ],
          ],
        ),
      ),
    );
  }
}
