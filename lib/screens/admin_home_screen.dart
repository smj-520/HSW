import 'package:flutter/material.dart';
import '../constants/admin_home.dart';
import '../services/app_i18n.dart';
import '../services/admin_services.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/blocked_account_guard.dart';
import './admin_report_screen.dart';
import './biller_screen.dart';
import './feedback_screen.dart';
import './user_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _authService = AdminAuthService();
  final _userService = AdminUserService();
  final _billerService = BillerService();
  final _feedbackService = FeedbackService();
  bool isLoading = false;
  int currentIndex = 0;
  int? studentCount;
  int? billerCount;
  int? newFeedbackCount;

  Future<void> logOut() async {
    setState(() => isLoading = true);
    await _authService.logOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  void onTabTap(int index) {
    setState(() => currentIndex = index);
    if (index == 0) {
      loadHomeCounts();
    }
  }

  void openPage(int index) {
    setState(() => currentIndex = index);
  }

  @override
  void initState() {
    super.initState();
    loadHomeCounts();
  }

  Future<void> loadHomeCounts() async {
    try {
      final users = await _userService.loadUserList();
      final billers = await _billerService.loadBillerList();
      final feedback = await _feedbackService.loadFeedbackList();
      if (!mounted) return;
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      setState(() {
        studentCount = users.where((user) => !user.isAdmin).length;
        billerCount = billers.length;
        newFeedbackCount =
            feedback.where((item) => item.createdAt.isAfter(weekAgo)).length;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        studentCount = null;
        billerCount = null;
        newFeedbackCount = null;
      });
    }
  }

  Widget homePage() {
    final width = MediaQuery.sizeOf(context).width;
    final twoCols = width >= 600;
    final maxDash = twoCols ? 680.0 : 440.0;
    final pad = twoCols ? 28.0 : 20.0;
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(child: _AdminHomeDecor()),
        ),
        SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 8, pad, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxDash),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                    Text(
                      AppI18n.t(
                        context,
                        en: 'Welcome, Admin',
                        ar: 'مرحباً، المسؤول',
                      ),
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppI18n.t(
                        context,
                        en: 'Manage the application easily',
                        ar: 'أدِر التطبيق بسهولة',
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    StaticCardGrid(
                      crossAxisCount: twoCols ? 2 : 1,
                      mainAxisSpacing: twoCols ? 16 : 12,
                      crossAxisSpacing: twoCols ? 16 : 12,
                      childAspectRatio: twoCols ? 1.12 : 2.35,
                      children: [
                        AdminCard(
                          color: AdminHomeColors.user,
                          glyphKey: 'user',
                          title: AppI18n.t(
                            context,
                            en: 'Manage User',
                            ar: 'إدارة المستخدمين',
                          ),
                          badge: studentCount == null
                              ? null
                              : AppI18n.t(
                                  context,
                                  en: '$studentCount students',
                                  ar: '$studentCount طالب',
                                ),
                          onTap: () => openPage(1),
                        ),
                        AdminCard(
                          color: AdminHomeColors.biller,
                          glyphKey: 'biller',
                          title: AppI18n.t(
                            context,
                            en: 'Manage Category',
                            ar: 'إدارة الفئات',
                          ),
                          badge: billerCount == null
                              ? null
                              : AppI18n.t(
                                  context,
                                  en: '$billerCount billers',
                                  ar: '$billerCount جهات',
                                ),
                          onTap: () => openPage(2),
                        ),
                        AdminCard(
                          color: AdminHomeColors.report,
                          glyphKey: 'report',
                          title: AppI18n.t(
                            context,
                            en: 'View Report',
                            ar: 'عرض التقرير',
                          ),
                          badge: AppI18n.t(
                            context,
                            en: 'This month',
                            ar: 'هذا الشهر',
                          ),
                          onTap: () => openPage(3),
                        ),
                        AdminCard(
                          color: AdminHomeColors.feedback,
                          glyphKey: 'feedback',
                          title: AppI18n.t(
                            context,
                            en: 'View Feedback',
                            ar: 'عرض الملاحظات',
                          ),
                          badge: (newFeedbackCount == null ||
                                  newFeedbackCount == 0)
                              ? null
                              : AppI18n.t(
                                  context,
                                  en: '$newFeedbackCount new',
                                  ar: '$newFeedbackCount جديدة',
                                ),
                          onTap: () => openPage(4),
                        ),
                      ],
                    ),
            ],
          ),
        ),
      ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      homePage(),
      const UserScreen(),
      const BillerScreen(),
      const AdminReportScreen(),
      const FeedbackScreen(),
    ];
    final scheme = Theme.of(context).colorScheme;

    final logoutLabel = AppI18n.t(context, en: 'Log Out', ar: 'تسجيل الخروج');
    Widget logoutChip({required bool visible}) {
      final chip = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: _AdminLogoutButton(
          label: logoutLabel,
          onPressed: isLoading ? null : logOut,
        ),
      );
      if (visible) return chip;
      return IgnorePointer(child: Opacity(opacity: 0, child: chip));
    }

    return BlockedAccountGuard(
      child: Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        centerTitle: true,
        automaticallyImplyLeading: false,
        toolbarHeight: 64,
        leadingWidth: 148,
        leading: logoutChip(visible: false),
        title: Text(
          AppI18n.t(context, en: 'Admin', ar: 'المسؤول'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        actions: [logoutChip(visible: true)],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : pages[currentIndex],
      ),
      bottomNavigationBar: AppBottomNav.admin(
        context: context,
        currentIndex: currentIndex,
        onSelected: onTabTap,
      ),
    ),
    );
  }
}

class _AdminLogoutButton extends StatefulWidget {
  const _AdminLogoutButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  State<_AdminLogoutButton> createState() => _AdminLogoutButtonState();
}

class _AdminLogoutButtonState extends State<_AdminLogoutButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.onPressed == null ? null : (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: widget.onPressed == null ? 0.55 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 108),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE15A5A),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE15A5A).withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.logout_rounded, size: 18, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminHomeDecor extends StatelessWidget {
  const _AdminHomeDecor();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        _ShimmerSweep(),
        _FallingCoinsLayer(),
      ],
    );
  }
}

class _ShimmerSweep extends StatefulWidget {
  const _ShimmerSweep();

  @override
  State<_ShimmerSweep> createState() => _ShimmerSweepState();
}

class _ShimmerSweepState extends State<_ShimmerSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _linear;
  late final Animation<double> _sweep;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
    _linear = CurvedAnimation(parent: _controller, curve: Curves.linear);
    _sweep = Tween<double>(begin: -1.4, end: 1.4).animate(_linear);
  }

  @override
  void dispose() {
    _linear.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _sweep,
      builder: (context, _) {
        return RepaintBoundary(
          child: CustomPaint(
            painter: _ShimmerPainter(_sweep.value),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  const _ShimmerPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final band = Rect.fromLTWH(size.width * t, 0, size.width * 0.28, size.height);
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0x00FFFFFF),
          Color(0x38FFFFFF),
          Color(0x00FFFFFF),
        ],
      ).createShader(band);
    canvas.drawRect(band, paint);
  }

  @override
  bool shouldRepaint(covariant _ShimmerPainter oldDelegate) => oldDelegate.t != t;
}

class _FallingCoinsLayer extends StatelessWidget {
  const _FallingCoinsLayer();

  static const _specs = <_CoinSpec>[
    _CoinSpec(x: 0.06, durationMs: 5400, phase: 0.05, size: 14),
    _CoinSpec(x: 0.18, durationMs: 7200, phase: 0.42, size: 18),
    _CoinSpec(x: 0.33, durationMs: 6100, phase: 0.18, size: 12),
    _CoinSpec(x: 0.47, durationMs: 8000, phase: 0.67, size: 16),
    _CoinSpec(x: 0.61, durationMs: 4900, phase: 0.29, size: 13),
    _CoinSpec(x: 0.74, durationMs: 7600, phase: 0.81, size: 17),
    _CoinSpec(x: 0.88, durationMs: 6500, phase: 0.53, size: 15),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final spec in _specs) _FallingCoin(spec: spec),
      ],
    );
  }
}

class _CoinSpec {
  const _CoinSpec({
    required this.x,
    required this.durationMs,
    required this.phase,
    required this.size,
  });

  final double x;
  final int durationMs;
  final double phase;
  final double size;
}

class _FallingCoin extends StatefulWidget {
  const _FallingCoin({required this.spec});

  final _CoinSpec spec;

  @override
  State<_FallingCoin> createState() => _FallingCoinState();
}

class _FallingCoinState extends State<_FallingCoin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _fall;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.spec.durationMs),
    );
    _fall = CurvedAnimation(parent: _controller, curve: Curves.linear);
    _controller.value = widget.spec.phase;
    _controller.repeat();
  }

  @override
  void dispose() {
    _fall.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return AnimatedBuilder(
      animation: _fall,
      builder: (context, child) {
        final size = MediaQuery.sizeOf(context);
        final top = -spec.size + (size.height + spec.size * 2) * _fall.value;
        return Stack(
          children: [
            Positioned(
              left: size.width * spec.x,
              top: top,
              child: child!,
            ),
          ],
        );
      },
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(spec.size),
          painter: const _CoinPainter(),
        ),
      ),
    );
  }
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFE2B93C));
    canvas.drawCircle(
      center,
      radius * 0.68,
      Paint()
        ..color = const Color(0xFFC9A227)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _CoinPainter oldDelegate) => false;
}
