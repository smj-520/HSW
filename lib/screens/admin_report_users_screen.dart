import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/admin_models.dart';
import '../services/admin_services.dart';
import '../services/app_i18n.dart';
import '../utils/admin_logic.dart';
import '../utils/admin_report_stats.dart';
import '../widgets/responsive_layout.dart';

class AdminReportUsersScreen extends StatefulWidget {
  const AdminReportUsersScreen({
    super.key,
    required this.kind,
    required this.range,
  });

  final ReportUserKind kind;
  final DateTimeRange range;

  @override
  State<AdminReportUsersScreen> createState() => _AdminReportUsersScreenState();
}

class _AdminReportUsersScreenState extends State<AdminReportUsersScreen> {
  final _userService = AdminUserService();
  final _search = TextEditingController();
  List<UserModel> _users = [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _title {
    switch (widget.kind) {
      case ReportUserKind.total:
        return AppI18n.t(context, en: 'Total Users', ar: 'إجمالي المستخدمين');
      case ReportUserKind.newly:
        return AppI18n.t(context, en: 'New Users', ar: 'مستخدمون جدد');
      case ReportUserKind.active:
        return AppI18n.t(context, en: 'Active Users', ar: 'مستخدمون نشطون');
      case ReportUserKind.inactive:
        return AppI18n.t(context, en: 'Inactive Users', ar: 'غير نشطين');
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final list = await _userService.loadUserList();
      if (!mounted) return;
      setState(() {
        _users = reportUsersByKind(
          kind: widget.kind,
          users: list,
          start: widget.range.start,
          end: widget.range.end,
        );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load users. Check Firebase rules.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pad = responsivePagePaddingX(MediaQuery.sizeOf(context).width);
    final visible = filterUsersByName(_users, _search.text);
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error, textAlign: TextAlign.center),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(pad, 8, pad, 24),
                    children: [
                      Text(
                        '${AppI18n.t(context, en: 'Total', ar: 'الإجمالي')}: ${_users.length}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateFormat('yyyy-MM-dd').format(widget.range.start)} → ${DateFormat('yyyy-MM-dd').format(widget.range.end)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: AppI18n.t(
                            context,
                            en: 'Search by name',
                            ar: 'ابحث بالاسم',
                          ),
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Theme.of(context).cardColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (visible.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Text(
                              AppI18n.t(
                                context,
                                en: 'No users found',
                                ar: 'لا يوجد مستخدمون',
                              ),
                              style: TextStyle(
                                fontSize: 16,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      else
                        for (final user in visible)
                          Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: scheme.primary.withValues(alpha: 0.12),
                                child: Icon(
                                  Icons.person_outline,
                                  color: scheme.primary,
                                ),
                              ),
                              title: Text(user.name),
                              subtitle: user.email.trim().isEmpty
                                  ? null
                                  : Text(user.email),
                            ),
                          ),
                    ],
                  ),
                ),
    );
  }
}
