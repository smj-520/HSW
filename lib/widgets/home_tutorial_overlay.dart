import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/home_tutorial_logic.dart';
import 'bilingual_caption.dart';

class HomeTutorialTargets {
  HomeTutorialTargets();

  final GlobalKey add = GlobalKey(debugLabel: 'tutorial-add');
  final GlobalKey budget = GlobalKey(debugLabel: 'tutorial-budget');
  final GlobalKey bills = GlobalKey(debugLabel: 'tutorial-bills');
  final GlobalKey bell = GlobalKey(debugLabel: 'tutorial-bell');

  GlobalKey keyFor(int step) {
    switch (step) {
      case 0:
        return add;
      case 1:
        return budget;
      case 2:
        return bills;
      default:
        return bell;
    }
  }

  double radiusFor(int step) {
    switch (step) {
      case 0:
        return 22;
      case 1:
        return 22;
      case 2:
        return 20;
      default:
        return 14;
    }
  }
}

class HomeTutorialOverlay extends StatefulWidget {
  const HomeTutorialOverlay({
    super.key,
    required this.targets,
    required this.onSkip,
    required this.onFinished,
  });

  final HomeTutorialTargets targets;
  final VoidCallback onSkip;
  final VoidCallback onFinished;

  static const stepCount = 4;

  @override
  State<HomeTutorialOverlay> createState() => _HomeTutorialOverlayState();
}

class _HomeTutorialOverlayState extends State<HomeTutorialOverlay> {
  int _step = 0;
  Rect? _hole;
  Size _cardSize = const Size(340, 460);

  bool get _ready => _step >= HomeTutorialOverlay.stepCount;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncTarget());
  }

  Future<void> _syncTarget() async {
    if (!mounted || _ready) {
      if (mounted) setState(() => _hole = null);
      return;
    }
    final key = widget.targets.keyFor(_step);
    final ctx = key.currentContext;
    if (ctx != null) {
      await Scrollable.ensureVisible(
        ctx,
        alignment: 0.42,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 40));
    if (!mounted) return;
    setState(() => _hole = _measure(key));
  }

  Rect? _measure(GlobalKey key) {
    final targetCtx = key.currentContext;
    final overlayBox = context.findRenderObject() as RenderBox?;
    if (targetCtx == null || overlayBox == null || !overlayBox.hasSize) {
      return null;
    }
    final box = targetCtx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final global = box.localToGlobal(Offset.zero);
    final local = overlayBox.globalToLocal(global);
    return (local & box.size).inflate(_step == 3 ? 10 : 6);
  }

  void _go(int step) {
    setState(() {
      _step = step;
      _hole = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncTarget());
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final safe = media.padding;
    final cardWidth = math.min(screen.width - 32, 420.0);
    final hole = _hole;
    final cardRect = _ready || hole == null
        ? Rect.fromCenter(
            center: Offset(screen.width / 2, screen.height * 0.48),
            width: cardWidth,
            height: _cardSize.height,
          )
        : placeTutorialCard(
            screen: screen,
            cardSize: Size(cardWidth, _cardSize.height),
            hole: hole,
            safe: safe,
          );

    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _SpotlightPainter(
                hole: _ready ? null : hole,
                radius: widget.targets.radiusFor(_step),
              ),
            ),
          ),
          if (!_ready && hole != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ArrowPainter(
                    from: _arrowFrom(cardRect, hole.center),
                    to: _arrowTo(cardRect, hole),
                    color: const Color(0xFF3BC56E),
                  ),
                ),
              ),
            ),
          Positioned(
            left: cardRect.left,
            top: cardRect.top,
            width: cardRect.width,
            child: MeasureSize(
              onChange: (size) {
                if (size.width == 0 || size.height == 0) return;
                if ((size.width - _cardSize.width).abs() < 1 &&
                    (size.height - _cardSize.height).abs() < 1) {
                  return;
                }
                setState(() => _cardSize = size);
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _ready ? _readyCard(context) : _stepCard(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Offset _arrowFrom(Rect card, Offset holeCenter) {
    final dx = (holeCenter.dx - card.center.dx).clamp(-card.width / 2 + 24, card.width / 2 - 24);
    if (holeCenter.dy >= card.bottom) {
      return Offset(card.center.dx + dx, card.bottom - 4);
    }
    if (holeCenter.dy <= card.top) {
      return Offset(card.center.dx + dx, card.top + 4);
    }
    return Offset(
      holeCenter.dx >= card.center.dx ? card.right - 8 : card.left + 8,
      card.center.dy,
    );
  }

  Offset _arrowTo(Rect card, Rect hole) {
    if (hole.center.dy >= card.bottom) {
      return Offset(hole.center.dx, hole.top - 6);
    }
    if (hole.center.dy <= card.top) {
      return Offset(hole.center.dx, hole.bottom + 6);
    }
    return Offset(
      hole.center.dx >= card.center.dx ? hole.left - 6 : hole.right + 6,
      hole.center.dy,
    );
  }

  Widget _stepCard(BuildContext context) {
    final copy = _copy(_step);
    return KeyedSubtree(
      key: ValueKey<int>(_step),
      child: _WhiteCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F8EC),
                borderRadius: BorderRadius.circular(20),
              ),
              child: BilingualCaption(
                english: 'Step ${_step + 1} of ${HomeTutorialOverlay.stepCount}',
                arabic: 'الخطوة ${_step + 1} من ${HomeTutorialOverlay.stepCount}',
                gap: 2,
                englishStyle: const TextStyle(
                  color: Color(0xFF1F8A4C),
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFE9F8EE),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(copy.icon, color: AppColors.homeAccent, size: 30),
            ),
            const SizedBox(height: 14),
            BilingualCaption(
              english: copy.titleEn,
              arabic: copy.titleAr,
              englishStyle: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.2,
                color: Color(0xFF1B2B24),
              ),
            ),
            const SizedBox(height: 10),
            BilingualCaption(
              english: copy.bodyEn,
              arabic: copy.bodyAr,
              englishStyle: const TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: Color(0xFF5B6560),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onSkip,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF3A3A3A),
                      side: const BorderSide(color: Color(0xFFD7DDD9)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const BilingualCaption(
                      english: 'Skip',
                      arabic: 'تخطي',
                      gap: 0,
                      englishStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                if (_step > 0) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _go(_step - 1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.homeAccent,
                        side: const BorderSide(color: Color(0xFFB7E0C6)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const BilingualCaption(
                        english: 'Back',
                        arabic: 'رجوع',
                        gap: 0,
                        englishStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () => _go(_step + 1),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF27AE60),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const BilingualCaption(
                      english: 'Next  →',
                      arabic: 'التالي  ←',
                      gap: 0,
                      englishStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _readyCard(BuildContext context) {
    return KeyedSubtree(
      key: const ValueKey('ready'),
      child: _WhiteCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFE7F8EE),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Color(0xFF27AE60),
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            const BilingualCaption(
              english: "You're Ready!",
              arabic: 'أنت جاهز!',
              englishStyle: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1B2B24),
              ),
            ),
            const SizedBox(height: 10),
            const BilingualCaption(
              english: 'Start managing your finances with Hostel Student Wallet.',
              arabic: 'ابدأ بإدارة أموالك مع محفظة الطالب السكني.',
              englishStyle: TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: Color(0xFF5B6560),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: widget.onFinished,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF27AE60),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const BilingualCaption(
                  english: 'Get Started',
                  arabic: 'ابدأ الآن',
                  gap: 0,
                  englishStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _StepCopy _copy(int step) {
    switch (step) {
      case 0:
        return const _StepCopy(
          icon: Icons.account_balance_wallet_outlined,
          titleEn: 'Add Your Expenses',
          titleAr: 'أضف مصروفاتك',
          bodyEn:
              'Tap the Add button and select Expense to record your spending. Enter the amount, category, and other required details.',
          bodyAr:
              'اضغط زر الإضافة واختر مصروف لتسجيل إنفاقك. أدخل المبلغ والفئة والتفاصيل المطلوبة.',
        );
      case 1:
        return const _StepCopy(
          icon: Icons.pie_chart_outline_rounded,
          titleEn: 'Set Your Budget',
          titleAr: 'حدد ميزانيتك',
          bodyEn:
              'Set monthly spending limits for different categories and monitor your expenses to stay within your budget.',
          bodyAr:
              'حدد حدود إنفاق شهرية للفئات المختلفة وتابع مصروفاتك للبقاء ضمن الميزانية.',
        );
      case 2:
        return const _StepCopy(
          icon: Icons.calendar_month_outlined,
          titleEn: 'View Your Bills',
          titleAr: 'عرض فواتيرك',
          bodyEn:
              'Check your bills, amounts, and due dates to keep track of upcoming and overdue payments.',
          bodyAr:
              'راجع فواتيرك ومبالغها وتواريخ استحقاقها لمتابعة المدفوعات القادمة والمتأخرة.',
        );
      default:
        return const _StepCopy(
          icon: Icons.notifications_none_rounded,
          titleEn: 'Manage Notifications',
          titleAr: 'إدارة الإشعارات',
          bodyEn:
              'Tap the bell to view important alerts about your balance, budget limits, and bill reminders.',
          bodyAr:
              'اضغط الجرس لعرض التنبيهات المهمة عن رصيدك وحدود الميزانية وتذكير الفواتير.',
        );
    }
  }
}

class _StepCopy {
  const _StepCopy({
    required this.icon,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
  });

  final IconData icon;
  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 10,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: child,
      ),
    );
  }
}

class MeasureSize extends StatefulWidget {
  const MeasureSize({super.key, required this.onChange, required this.child});

  final ValueChanged<Size> onChange;
  final Widget child;

  @override
  State<MeasureSize> createState() => _MeasureSizeState();
}

class _MeasureSizeState extends State<MeasureSize> {
  Size? _last;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      if (_last == box.size) return;
      _last = box.size;
      widget.onChange(box.size);
    });
    return widget.child;
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.hole, required this.radius});

  final Rect? hole;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Path()..addRect(Offset.zero & size);
    final holeRect = hole;
    if (holeRect != null) {
      dim
        ..fillType = PathFillType.evenOdd
        ..addRRect(
          RRect.fromRectAndRadius(holeRect, Radius.circular(radius)),
        );
    }
    canvas.drawPath(
      dim,
      Paint()..color = const Color(0xD91A1A1A),
    );
    if (holeRect == null) return;
    final rrect = RRect.fromRectAndRadius(holeRect, Radius.circular(radius));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFF3BC56E).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFF7DFFB0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.hole != hole || oldDelegate.radius != radius;
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter({
    required this.from,
    required this.to,
    required this.color,
  });

  final Offset from;
  final Offset to;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final delta = to - from;
    if (delta.distance < 8) return;
    final perp = Offset(-delta.dy, delta.dx);
    final bulge = perp.distance == 0
        ? Offset.zero
        : perp / perp.distance * (delta.distance * 0.28).clamp(28, 70);
    final control = Offset.lerp(from, to, 0.45)! + bulge;
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);

    final tangent = (to - control);
    final angle = math.atan2(tangent.dy, tangent.dx);
    const head = 18.0;
    final tip = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - head * math.cos(angle - 0.55),
        to.dy - head * math.sin(angle - 0.55),
      )
      ..lineTo(
        to.dx - head * math.cos(angle + 0.55),
        to.dy - head * math.sin(angle + 0.55),
      )
      ..close();
    canvas.drawPath(tip, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter oldDelegate) {
    return oldDelegate.from != from ||
        oldDelegate.to != to ||
        oldDelegate.color != color;
  }
}
