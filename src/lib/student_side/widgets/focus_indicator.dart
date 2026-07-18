import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gemini_demo/providers/stopwatch_provider.dart';
import '/services/focus_points_service.dart';

class FocusIndicatorOverlay {
  static OverlayEntry? _entry;
  static Offset _position = const Offset(20, 100);
  static Timer? _updateTimer;

  static final Color _primaryGreen = Colors.green[700]!;
  static final Color _accentTeal = Colors.teal[600]!;

  static void show(BuildContext context) {
    if (_entry != null) return;

    _entry = OverlayEntry(
      builder: (context) {
        return Consumer<StopwatchProvider>(
          builder: (context, stopwatch, _) {
            if (!stopwatch.isBubbleVisible) return const SizedBox.shrink();

            final studiedTime = Duration(seconds: stopwatch.secondsElapsed);

            return Positioned(
              left: _position.dx,
              top: _position.dy,
              child: Draggable(
                feedback: _buildBubble(context, studiedTime),
                childWhenDragging: const SizedBox.shrink(),
                onDragEnd: (details) {
                  _position = details.offset;
                  _entry?.markNeedsBuild();
                },
                child: GestureDetector(
                  onTap: () async {
                    int remainingPoints =
                        await FocusPointsService.pointsRemaining();
                    int sessionPoints = FocusPointsService.calculatePoints(
                      studiedTime,
                    );
                    sessionPoints = sessionPoints.clamp(0, remainingPoints);

                    showDialog(
                      context: context,
                      builder:
                          (context) => _buildDetailDialog(
                            context,
                            stopwatch,
                            sessionPoints,
                          ),
                    );
                  },
                  child: _buildBubble(context, studiedTime),
                ),
              ),
            );
          },
        );
      },
    );

    Overlay.of(context).insert(_entry!);

    _updateTimer?.cancel();
    _updateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _entry?.markNeedsBuild();
    });
  }

  static void hide() {
    _updateTimer?.cancel();
    _updateTimer = null;
    _entry?.remove();
    _entry = null;
  }

  static Widget _buildBubble(BuildContext context, Duration studiedTime) {
    return FutureBuilder<int>(
      future: FocusPointsService.pointsRemaining(),
      builder: (context, snapshot) {
        int remainingPoints = snapshot.data ?? 100;
        int sessionPoints = FocusPointsService.calculatePoints(studiedTime);
        sessionPoints = sessionPoints.clamp(0, remainingPoints);

        return Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_primaryGreen, _accentTeal],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _primaryGreen.withOpacity(0.4),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.timer_rounded, color: Colors.white, size: 24),
              Text(
                "+$sessionPoints",
                style: const TextStyle(
                  color: Colors.yellowAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _buildDetailDialog(
    BuildContext context,
    StopwatchProvider stopwatch,
    int points,
  ) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _primaryGreen.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.timer_rounded, color: _primaryGreen, size: 32),
            ),
            const SizedBox(height: 16),
            const Text(
              "Focus Session",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        "Time",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stopwatch.formattedTime,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                  Container(width: 1, height: 40, color: Colors.grey[300]),
                  Column(
                    children: [
                      Text(
                        "Points",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.stars_rounded,
                            size: 18,
                            color: Colors.amber,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "$points",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      stopwatch.hideBubble();
                      Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text("Hide Bubble"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text("Keep Going"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
