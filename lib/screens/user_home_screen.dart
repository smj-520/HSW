import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../models/bill_model.dart';
import '../models/home_finance_data.dart';
import '../services/category_catalog.dart';
import '../navigation/app_transitions.dart';
import '../services/app_i18n.dart';
import '../services/analytics_service.dart';
import '../services/bill_reminder_service.dart';
import '../services/bill_service.dart';
import '../services/in_app_notification_service.dart';
import '../services/notification_preference_service.dart';
import '../services/app_onboarding_store.dart';
import '../services/home_tutorial_store.dart';
import '../services/wallet_alert_service.dart';
import '../core/transaction_clean_start.dart';
import '../services/finance_repository.dart';
import '../services/user_profile_repository.dart';
import '../utils/formatters.dart';
import '../utils/wallet_tc_logic.dart';
import '../widgets/bills_widgets.dart';
import './report_screen.dart';
import './transaction_screen.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/blocked_account_guard.dart';
import './add_transaction_screen.dart';
import './notifications_screen.dart';
import './add_bill_screen.dart';
import './bills_screen.dart';
import './app_onboarding_screen.dart';
import './home_screen.dart';
import '../widgets/home_tutorial_overlay.dart';
import './settings_screen.dart';
import './chat_screen.dart';
import './savings_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _index = 0;
  String _firstName = 'there';
  HomeFinanceData _data = HomeFinanceData.empty();
  final _financeRepo = FinanceRepository();
  final _alerts = WalletAlertService();
  StreamSubscription<HomeFinanceData>? _financeSub;
  Timer? _notifyDebounce;
  bool _onboardingChecked = false;
  bool _showOnboarding = false;
  bool _showHomeTutorial = false;
  final _tutorialTargets = HomeTutorialTargets();

  @override
  void initState() {
    super.initState();
    _loadFirstName();
    _resolveOnboarding();
    _bindNotificationsThenListen();
    CategoryCatalog.instance.addListener(_onCatalog);
    InAppNotificationService.instance.addListener(_onInbox);
    AnalyticsService().log(AnalyticsService.pageHome);
  }

  void _onCatalog() {
    if (mounted) setState(() {});
  }

  void _onInbox() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CategoryCatalog.instance.removeListener(_onCatalog);
    InAppNotificationService.instance.removeListener(_onInbox);
    _notifyDebounce?.cancel();
    _financeSub?.cancel();
    super.dispose();
  }

  User? get _sessionUser {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser;
  }

  Future<void> _resolveOnboarding() async {
    final uid = _sessionUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _onboardingChecked = true);
      return;
    }
    var show = false;
    try {
      show = await AppOnboardingStore.instance.shouldShow(uid);
    } catch (_) {
      show = false;
    }
    if (!mounted) return;
    var showTutorial = false;
    if (!show) {
      try {
        showTutorial = await HomeTutorialStore.instance.shouldShow(uid);
      } catch (_) {
        showTutorial = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _onboardingChecked = true;
      _showOnboarding = show;
      _showHomeTutorial = showTutorial;
    });
  }

  Future<void> _finishOnboarding() async {
    final uid = _sessionUser?.uid;
    if (uid != null) {
      await AppOnboardingStore.instance.markCompleted(uid);
    }
    var showTutorial = false;
    if (uid != null) {
      try {
        showTutorial = await HomeTutorialStore.instance.shouldShow(uid);
      } catch (_) {
        showTutorial = false;
      }
    }
    if (mounted) {
      setState(() {
        _showOnboarding = false;
        _showHomeTutorial = showTutorial;
      });
    }
  }

  Future<void> _finishHomeTutorial({required bool skipped}) async {
    final uid = _sessionUser?.uid;
    if (uid != null) {
      await HomeTutorialStore.instance.markFinished(uid, skipped: skipped);
    }
    if (mounted) setState(() => _showHomeTutorial = false);
  }

  Future<void> _bindNotificationsThenListen() async {
    final uid = _sessionUser?.uid;
    if (uid != null) {
      await NotificationPreferenceService.instance.bind(uid);
    }
    if (!mounted) return;
    _listenFinance();
  }

  void _listenFinance() {
    _financeSub?.cancel();
    final user = _sessionUser;
    if (user == null) {
      setState(() => _data = HomeFinanceData.empty());
      return;
    }
    () async {
      try {
        await TransactionCleanStart.run(uid: user.uid);
      } catch (_) {}
      if (!mounted) return;
      _financeSub = _financeRepo.watch(user.uid).listen(
        (data) {
          if (!mounted) return;
          setState(() => _data = data);
          _notifyDebounce?.cancel();
          _notifyDebounce = Timer(const Duration(milliseconds: 700), () {
            if (!mounted) return;
            BillReminderService.instance.rescheduleUnpaid(user.uid);
            _refreshAlerts(user.uid, data);
          });
        },
        onError: (_) {
          if (!mounted) return;
          setState(() => _data = HomeFinanceData.empty());
        },
      );
    }();
  }

  Future<void> _refreshAlerts(String uid, HomeFinanceData data) async {
    try {
      await _alerts.evaluate(uid: uid, data: data);
    } catch (_) {}
  }

  Future<void> _loadFirstName() async {
    final user = _sessionUser;
    Map<String, dynamic>? profile;
    if (user != null) {
      try {
        profile = await UserProfileRepository().getUserProfile(user.uid);
      } catch (_) {
        profile = null;
      }
    }
    if (!mounted) return;
    final profileName = (profile?['displayName'] as String?)?.trim();
    setState(() {
      _firstName = resolveFirstName(
        displayName: (profileName != null && profileName.isNotEmpty)
            ? profileName
            : user?.displayName,
        email: user?.email,
      );
    });
  }

  Future<void> _openBillDetails(BillItem bill) async {
    final model = BillModel(
      id: bill.id,
      userId: bill.userId.isNotEmpty ? bill.userId : (_sessionUser?.uid ?? ''),
      name: bill.name,
      amountBaisa: bill.amountBaisa,
      dueDate: bill.dueDate,
      status: bill.status,
      note: bill.note,
      billerId: bill.billerId,
      category: bill.category,
    );
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: UnpaidBillCard(
            bill: model,
            onMarkPaid: () async {
              Navigator.of(ctx).pop();
              final uid = _sessionUser?.uid;
              if (uid == null) return;
              final wallet = await _financeRepo.load(uid);
              final payError = payBillError(
                balanceBaisa: wallet.totalBalance,
                bill: model,
              );
              if (payError != null) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(payError)),
                );
                return;
              }
              final error = await BillService().markBillAsPaid(uid: uid, bill: model);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    error ??
                AppI18n.t(
                  context,
                          en: 'Bill marked as paid',
                          ar: 'تم تعليم الفاتورة كمدفوعة',
                        ),
                  ),
              ),
            );
          },
          ),
        );
      },
    );
  }

  void _openAdd(TransactionKind kind) {
    if (kind == TransactionKind.saving) {
      Navigator.of(context).push(
        AppTransitions.fadeSlideSheet(
          const SavingsScreen(),
          routeName: '/savings',
        ),
      );
      return;
    }
    Navigator.of(context).push(
      AppTransitions.fadeSlideSheet(
        AddTransactionScreen(kind: kind),
        routeName: '/add-${kind.name}',
      ),
    );
  }

  Future<void> _openAddPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return AddTransactionPickerSheet(
          onSelected: (kind) {
            Navigator.of(context).pop();
            _openAdd(kind);
          },
        );
      },
    );
  }

  Future<void> _openNotifications() async {
    if (!mounted) return;
    await Navigator.of(context).push(
      AppTransitions.fadeSlideSheet(
        const NotificationsScreen(),
        routeName: '/notifications',
      ),
    );
  }

  void _onNavSelected(int index) {
    if (index == 2) {
      _openAddPicker();
      return;
    }
    setState(() => _index = index);
    if (index == 0) AnalyticsService().log(AnalyticsService.pageHome);
    if (index == 1) AnalyticsService().log(AnalyticsService.pageTransactions);
  }

  @override
  Widget build(BuildContext context) {
    if (!_onboardingChecked) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }
    if (_showOnboarding) {
      return AppOnboardingScreen(onFinished: _finishOnboarding);
    }

    final pages = <Widget>[
      HomeScreen(
        firstName: _firstName,
        data: _data,
        tutorialTargets: _tutorialTargets,
        onNotificationTap: _openNotifications,
        unreadCount: InAppNotificationService.instance.unreadCount,
        onAddExpenseSaved: ({
          required String categoryId,
          required String categoryName,
          required int amountBaisa,
          required String note,
          required DateTime date,
        }) async {
          final uid = _sessionUser?.uid;
          if (uid == null) return '';
          return _financeRepo.addTransaction(
            uid: uid,
            kind: TransactionKind.expense,
            amountBaisa: amountBaisa,
            note: note,
            category: categoryId,
            date: date,
          );
        },
        onUndoExpense: (id) async {
          final uid = _sessionUser?.uid;
          if (uid == null) return;
          await _financeRepo.deleteTransaction(uid: uid, id: id);
        },
        onViewAllOverview: () => setState(() => _index = 1),
        onViewAllBills: () {
          AnalyticsService().log(AnalyticsService.pageBills);
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const BillsScreen()),
          );
        },
        onAddBill: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const AddBillScreen()),
          );
        },
        onBillTap: (bill) => _openBillDetails(bill),
      ),
      const TransactionScreen(),
      const SizedBox.shrink(),
      const ReportScreen(),
      const SettingsScreen(isAdmin: false),
    ];

    return BlockedAccountGuard(
      child: Stack(
        fit: StackFit.expand,
          children: [
          Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: KeyedSubtree(
                key: ValueKey<int>(_index),
                child: pages[_index],
              ),
            ),
            bottomNavigationBar: AppBottomNav.student(
              context: context,
              currentIndex: _index,
              onSelected: _onNavSelected,
              addTargetKey: _tutorialTargets.add,
            ),
            floatingActionButton: (_showHomeTutorial || _index != 0)
                ? null
                : FloatingActionButton(
                    backgroundColor: const Color(0xFF27AE60),
                    foregroundColor: Colors.white,
                    tooltip: AppI18n.t(
                context,
                      en: 'AI Assistant',
                      ar: 'المساعد الذكي',
                    ),
                    onPressed: () => openHostelChatbot(context),
                    child: const Icon(Icons.smart_toy_rounded),
                  ),
          ),
          if (_showHomeTutorial && _index == 0)
            HomeTutorialOverlay(
              targets: _tutorialTargets,
              onSkip: () => _finishHomeTutorial(skipped: true),
              onFinished: () => _finishHomeTutorial(skipped: false),
            ),
        ],
      ),
    );
  }
}
