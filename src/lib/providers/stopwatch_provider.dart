import 'dart:async';
import 'package:flutter/material.dart';

class StopwatchProvider with ChangeNotifier {
  int _secondsElapsed = 0;
  bool _isRunning = false;
  bool _isResuming = false;
  bool _isBubbleVisible = true;
  bool _isStarted = false;
  Timer? _timer;

  int get secondsElapsed => _secondsElapsed;
  bool get isRunning => _isRunning;
  bool get isResuming => _isResuming;
  bool get isBubbleVisible => _isBubbleVisible;
  bool get isStarted => _isStarted;

  Duration get elapsed => Duration(seconds: _secondsElapsed);

  String get formattedTime {
    final h = elapsed.inHours;
    final m = elapsed.inMinutes % 60;
    final s = elapsed.inSeconds % 60;
    return "${h.toString().padLeft(2, '0')}:"
        "${m.toString().padLeft(2, '0')}:"
        "${s.toString().padLeft(2, '0')}";
  }

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _isStarted = true;
    _isBubbleVisible = true;
    _timer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      _secondsElapsed++;
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> resume() async {
    if (_isRunning || _isResuming) return;
    if (_isStarted == true) {
      _isResuming = true;
      _isBubbleVisible = true;
      notifyListeners();

      await Future.delayed(const Duration(seconds: 1));

      if (!_isResuming) return;

      _isResuming = false;
      _isRunning = true;

      _timer = Timer.periodic(const Duration(milliseconds: 10), (_) {
        _secondsElapsed++;
        notifyListeners();
      });
      notifyListeners();
    }
  }

  void stop() {
    reset();
  }

  void pause() {
    if (!_isRunning && !_isResuming) return;
    if (_isStarted) {
      _isRunning = false;
      _isResuming = false;
      _timer?.cancel();
      notifyListeners();
    }
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    _secondsElapsed = 0;
    _isRunning = false;
    _isResuming = false;
    _isStarted = false;
    _isBubbleVisible = true;
    notifyListeners();
  }

  void hideBubble() {
    if (!_isBubbleVisible) return;
    _isBubbleVisible = false;
    notifyListeners();
  }

  void showBubble() {
    if (_isBubbleVisible) return;
    _isBubbleVisible = true;
    notifyListeners();
  }
}
