import 'package:flutter/material.dart';
import 'dart:async';

class NavigationGuard extends StatefulWidget {
  final Widget child;
  final VoidCallback onExitConfirmed;

  const NavigationGuard({
    super.key,
    required this.child,
    required this.onExitConfirmed,
  });

  @override
  State<NavigationGuard> createState() => _NavigationGuardState();
}

class _NavigationGuardState extends State<NavigationGuard> {
  DateTime? lastBackPress;

  Future<bool> _handleExit() async {
    final now = DateTime.now();
    if (lastBackPress == null ||
        now.difference(lastBackPress!) > const Duration(seconds: 2)) {
      lastBackPress = now;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Press back again to exit Focus Mode"),
          duration: Duration(seconds: 2),
        ),
      );
      return false; // block exit on first back press
    }

    widget.onExitConfirmed();
    return true; // allow exit
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // block direct popping unless allowed
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return; // already popped, do nothing

        final shouldExit = await _handleExit();
        if (shouldExit && mounted) {
          Navigator.of(context).maybePop(result); // exit if confirmed
        }
      },
      child: widget.child,
    );
  }
}
