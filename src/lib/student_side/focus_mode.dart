import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showcaseview/showcaseview.dart';
import '../models/badge_model.dart' as app_badge;
import '../providers/stopwatch_provider.dart';
import '../services/badge_service.dart';
import '../services/dnd_service.dart';
import '../services/focus_points_service.dart';
import '../student_side/widgets/focus_indicator.dart';

class FocusMode extends StatefulWidget {
  const FocusMode({super.key});

  @override
  State<FocusMode> createState() => _FocusModeState();
}

class _FocusModeState extends State<FocusMode> {
  int _activeStep = 0;
  final int _totalSteps = 5;

  Future<void> _disableOnboardingPermanently(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showFocusModeOnboarding', false);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Tutorial will not be shown again."),
          duration: Duration(seconds: 2),
        ),
      );
      try {
        ShowCaseWidget.of(context).dismiss();
      } catch (_) {}
    }
  }

  void _skipOnboarding(BuildContext context) {
    try {
      ShowCaseWidget.of(context).dismiss();
    } catch (_) {}
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showFocusModeOnboarding', false);
  }

  @override
  Widget build(BuildContext context) {
    return ShowCaseWidget(
      blurValue: 1,
      disableBarrierInteraction: true,
      onStart: (index, key) {
        setState(() {
          _activeStep = index ?? 0;
        });
      },
      onComplete: (index, key) {
        if (index == _totalSteps - 1) {
          _completeOnboarding();
        }
      },
      globalFloatingActionWidget: (showcaseContext) {
        if (_activeStep == _totalSteps - 1) {
          return const FloatingActionWidget(child: SizedBox.shrink());
        }
        return FloatingActionWidget(
          left: 20,
          bottom: 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(
                onPressed: () => _skipOnboarding(showcaseContext),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  foregroundColor: Colors.white.withOpacity(0.75),
                ),
                child: Text(
                  'Skip Tutorial',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white.withOpacity(0.75),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _disableOnboardingPermanently(showcaseContext),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  foregroundColor: Colors.white.withOpacity(0.5),
                ),
                child: const Text(
                  "Don't show again",
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        );
      },
      builder: (context) => const _FocusModeContent(),
    );
  }
}

class _FocusModeContent extends StatefulWidget {
  const _FocusModeContent();

  @override
  State<_FocusModeContent> createState() => _FocusModeContentState();
}

class _FocusModeContentState extends State<_FocusModeContent>
    with TickerProviderStateMixin {
  final GlobalKey _titleKey = GlobalKey();
  final GlobalKey _timerKey = GlobalKey();
  final GlobalKey _pointsInfoKey = GlobalKey();
  final GlobalKey _startKey = GlobalKey();
  final GlobalKey _stopKey = GlobalKey();

  // Animation Controller for the "Breathing" effect
  late AnimationController _breathingController;
  late Animation<double> _breathingAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startShowcase());

    // Setup Breathing Animation
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true); // Loops back and forth

    _breathingAnimation = CurvedAnimation(
      parent: _breathingController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _breathingController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stopwatch = Provider.of<StopwatchProvider>(context, listen: false);
    if (stopwatch.isRunning) {
      FocusIndicatorOverlay.show(context);
    }
  }

  Future<void> _startShowcase() async {
    final prefs = await SharedPreferences.getInstance();
    final bool shouldShow = prefs.getBool('showFocusModeOnboarding') ?? true;

    if (!shouldShow || !mounted) return;

    final keys = [_titleKey, _timerKey, _pointsInfoKey, _startKey, _stopKey];

    // Small delay ensures the widget tree is fully ready
    await Future.delayed(const Duration(milliseconds: 100));

    if (mounted) {
      try {
        ShowCaseWidget.of(context).startShowCase(keys);
      } catch (e) {
        debugPrint("Showcase start error: $e");
      }
    }
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showFocusModeOnboarding', false);
    if (mounted) {
      try {
        ShowCaseWidget.of(context).dismiss();
      } catch (_) {}
    }
  }

  Widget _buildShowcase({
    required GlobalKey key,
    required Widget child,
    required String description,
    String? title,
    required int stepIndex,
    required int totalSteps,
    ShapeBorder? targetShapeBorder,
    BorderRadius? targetBorderRadius,
    TooltipPosition? tooltipPosition,
  }) {
    return Showcase.withWidget(
      key: key,
      targetShapeBorder: targetShapeBorder ?? const RoundedRectangleBorder(),
      targetBorderRadius: targetBorderRadius,
      tooltipPosition: tooltipPosition,
      disposeOnTap: false,
      onTargetClick: () {},
      container: Container(
        width: 300,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (stepIndex > 0)
                  TextButton(
                    onPressed: () {
                      ShowCaseWidget.of(context).previous();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey[600],
                    ),
                    child: const Text("Previous"),
                  )
                else
                  const SizedBox(width: 60),
                if (stepIndex < totalSteps - 1)
                  ElevatedButton(
                    onPressed: () {
                      ShowCaseWidget.of(context).next();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text("Next"),
                  )
                else
                  ElevatedButton(
                    onPressed: _completeOnboarding,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text("Done"),
                  ),
              ],
            ),
          ],
        ),
      ),
      child: child,
    );
  }

  Future<void> _startFocus(
    BuildContext context,
    StopwatchProvider stopwatch,
  ) async {
    final hasPerm = await DndService.hasPermission();

    if (!hasPerm) {
      final open = await showDialog<bool>(
        context: context,
        builder:
            (context) => AlertDialog(
              title: const Text('Grant Do Not Disturb access'),
              content: const Text(
                'To block notifications during Focus Mode, please grant "Do Not Disturb" access in settings. '
                'We will open the settings screen for you.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Open Settings'),
                ),
              ],
            ),
      );

      if (open != true) return;

      await DndService.enableDnd();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Opened settings — grant the access then press START again',
            ),
          ),
        );
      }
      return;
    }

    final enabled = await DndService.enableDnd();
    if (enabled && mounted) {
      await showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              title: const Text('Focus Mode Started'),
              content: const Text(
                'Focus Mode is now active.\n\n'
                'Be aware:\n'
                '• Closing the app entirely will end your session.\n'
                '• Leaving the app will pause your session.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Got it'),
                ),
              ],
            ),
      );

      stopwatch.start();
      FocusIndicatorOverlay.show(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Focus Mode started — notifications blocked'),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not enable Do Not Disturb.')),
      );
    }
  }

  Future<void> _stopFocus(
    BuildContext context,
    StopwatchProvider stopwatch,
  ) async {
    if (!stopwatch.isRunning) return;

    final elapsed = Duration(seconds: stopwatch.secondsElapsed);

    if (elapsed.inHours >= 1 && mounted) {
      BadgeService().awardBadge(context, app_badge.BadgeType.focusChampion);
    }

    final pointsEarned = await FocusPointsService.awardPoints(elapsed);
    final studiedTime = stopwatch.formattedTime;

    if (!mounted) return;

    await showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Session Ended'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Great job!",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 8),
                Text("Total Focus Time: $studiedTime"),
                Text(
                  "Points Earned: +$pointsEarned",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber[800],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  final restored = await DndService.disableDnd();
                  if (!restored && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not restore notifications (permission missing).',
                        ),
                      ),
                    );
                  }
                  stopwatch.stop();
                  FocusIndicatorOverlay.hide();
                  if (mounted) {
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('OK', style: TextStyle(color: Colors.green)),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stopwatch = Provider.of<StopwatchProvider>(context);
    final isRunning = stopwatch.isRunning;
    const int totalSteps = 5;

    // --- DYNAMIC STYLING VARIABLES ---

    // Transitioning Background Colors
    final Color bgColorStart =
        isRunning ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE);
    final Color bgColorEnd =
        isRunning ? Colors.green.shade100 : Colors.red.shade50;

    // Glow Colors
    final Color glowColor =
        isRunning
            ? Colors.greenAccent[700]!
            : Colors.redAccent.withOpacity(0.6);

    // Border Color
    final Color borderColor = isRunning ? Colors.green : Colors.red.shade200;

    // Text Color
    final Color textColor = isRunning ? Colors.green[900]! : Colors.red[900]!;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [bgColorStart, bgColorEnd],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildShowcase(
                key: _titleKey,
                stepIndex: 0,
                totalSteps: totalSteps,
                title: 'Focus Mode',
                description:
                    'Welcome to Focus Mode! Your space to study without distractions.',
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      child: Icon(
                        isRunning
                            ? Icons.self_improvement
                            : Icons.timer_outlined,
                        key: ValueKey(isRunning),
                        size: 48,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isRunning ? 'FOCUSED' : 'READY TO FOCUS',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 50),

              // --- THE BREATHING TIMER ORB ---
              _buildShowcase(
                key: _timerKey,
                stepIndex: 1,
                totalSteps: totalSteps,
                title: 'Your Timer',
                description: 'This timer tracks your session. Stay in the app!',
                targetShapeBorder: const CircleBorder(),
                child: AnimatedBuilder(
                  animation: _breathingAnimation,
                  builder: (context, child) {
                    // Calculate breathing values
                    final double spread = 5 + (_breathingAnimation.value * 15);
                    final double blur = 20 + (_breathingAnimation.value * 20);

                    return Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        // Multiple shadows for depth and glow
                        boxShadow: [
                          // Inner ambient shadow
                          BoxShadow(
                            color: glowColor.withOpacity(0.1),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                          // The main breathing glow
                          BoxShadow(
                            color: glowColor.withOpacity(isRunning ? 0.6 : 0.3),
                            blurRadius: blur,
                            spreadRadius: spread,
                          ),
                        ],
                        border: Border.all(
                          color: borderColor.withOpacity(0.5),
                          width: 4,
                        ),
                      ),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 300),
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            shadows: [
                              Shadow(
                                color: glowColor.withOpacity(0.3),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Text(stopwatch.formattedTime),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 30),

              // Info Pill
              _buildShowcase(
                key: _pointsInfoKey,
                stepIndex: 2,
                totalSteps: totalSteps,
                title: 'Earn Points!',
                description: 'The longer you focus, the more points you earn.',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            color: Colors.amber[700],
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "Focus Rewards",
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "30 min = 10 pts  •  +5 pts every 10 min",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 50),

              // Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildShowcase(
                    key: _startKey,
                    stepIndex: 3,
                    totalSteps: totalSteps,
                    title: 'Start',
                    description: 'Begin your distraction-free session.',
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: isRunning ? 0.5 : 1.0,
                      child: ElevatedButton(
                        onPressed:
                            stopwatch.isRunning
                                ? null
                                : () => _startFocus(context, stopwatch),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          elevation: isRunning ? 0 : 8,
                          shadowColor: Colors.green.withOpacity(0.5),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: const Text(
                          'START',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  _buildShowcase(
                    key: _stopKey,
                    stepIndex: 4,
                    totalSteps: totalSteps,
                    title: 'Stop',
                    description: 'End session and claim points.',
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: isRunning ? 1.0 : 0.5,
                      child: ElevatedButton(
                        onPressed:
                            stopwatch.isRunning
                                ? () => _stopFocus(context, stopwatch)
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          elevation: isRunning ? 8 : 0,
                          shadowColor: Colors.redAccent.withOpacity(0.5),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: const Text(
                          'STOP',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
