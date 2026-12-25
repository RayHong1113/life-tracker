import 'package:flutter/material.dart';

/// Utility for displaying compact, floating pill-style SnackBar notifications.
class AppSnackBar {
  const AppSnackBar._();

  static void show(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    // Clear previous SnackBar to avoid queuing notifications on rapid taps
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline, color: Colors.white70, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 2.0,
        backgroundColor: const Color(0xFF323F4B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.0),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 16.0),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
