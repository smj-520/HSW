import 'package:flutter/material.dart';

import '../models/admin_models.dart';
import '../services/admin_services.dart';
import '../services/app_i18n.dart';
import '../theme/app_colors.dart';
import '../utils/admin_logic.dart';
import '../widgets/responsive_layout.dart';

class UserScreen extends StatefulWidget {
  const UserScreen({super.key});

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> {
  final _userService = AdminUserService();
  final _search = TextEditingController();
  List<UserModel> userList = [];
  bool isLoading = true;
  String errorMessage = '';
  String? expandedUid;

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> loadUsers() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final list = await _userService.loadUserList();
      if (!mounted) return;
      setState(() {
        userList = list;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Could not load users. Check Firebase rules.';
      });
    }
  }

  List<UserModel> filteredList() {
    final visible = userList.where((user) {
      final name = user.name.trim().toLowerCase();
      if (name == 'no name') return false;
      if (user.isBlocked && name == 'hajer') return false;
      return true;
    }).toList();
    return filterUsersByName(visible, _search.text);
  }

  void toggleView(String uid) {
    setState(() {
      expandedUid = expandedUid == uid ? null : uid;
    });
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

    final visible = filteredList();
    final maxW = responsiveContentMaxWidth(MediaQuery.sizeOf(context).width);
    return Column(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: AppI18n.t(context, en: 'Search by name', ar: 'ابحث بالاسم'),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        AppI18n.t(context, en: 'Nothing here yet', ar: 'لا يوجد شيء هنا بعد'),
                        style: const TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      primary: false,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final user = visible[index];
                        return _UserCard(
                          user: user,
                          expanded: expandedUid == user.uid,
                          onView: () => toggleView(user.uid),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.expanded,
    required this.onView,
  });

  final UserModel user;
  final bool expanded;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final active = loggedInWithin30Days(user.lastLoginAt);
    final badgeColor = active ? AppColors.success : AppColors.error;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outline.withValues(alpha: dark ? 0.24 : 0.14)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.homeAccent.withValues(alpha: dark ? 0.24 : 0.12),
                  child: Icon(Icons.person_outline, color: AppColors.homeAccent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        textAlign: TextAlign.start,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: dark ? 0.22 : 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            active
                                ? AppI18n.t(context, en: 'Active', ar: 'نشط')
                                : AppI18n.t(context, en: 'Inactive', ar: 'غير نشط'),
                            style: TextStyle(
                              color: badgeColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: onView,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.homeAccent,
                    backgroundColor: AppColors.homeAccent.withValues(alpha: dark ? 0.18 : 0.10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    minimumSize: const Size(64, 36),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    AppI18n.t(context, en: 'View', ar: 'عرض'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        Divider(height: 1, color: scheme.outline.withValues(alpha: 0.25)),
                        const SizedBox(height: 12),
                        _detailRow(
                          context,
                          Icons.badge_outlined,
                          AppI18n.t(context, en: 'Full Name', ar: 'الاسم الكامل'),
                          user.name,
                        ),
                        const SizedBox(height: 10),
                        _detailRow(
                          context,
                          Icons.mail_outline,
                          AppI18n.t(context, en: 'Email Address', ar: 'البريد الإلكتروني'),
                          user.email.trim().isEmpty
                              ? AppI18n.t(context, en: 'Not available', ar: 'غير متوفر')
                              : user.email,
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.homeAccent),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
