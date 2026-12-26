import 'package:flutter/material.dart';

/// Privacy and terms confirmation dialog shown before launching Google Sign-In.
class GoogleConsentDialog extends StatelessWidget {
  const GoogleConsentDialog({super.key});

  /// Displays the consent dialog and returns `true` if the user agrees.
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const GoogleConsentDialog(),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.account_circle, color: Color(0xFF4285F4), size: 24),
          SizedBox(width: 8),
          Text(
            'Google Privacy & Terms',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'By signing in with Google, you authorize Life Tracker to access your Google account name, email address, and profile photo for cloud data synchronization.',
            style: TextStyle(fontSize: 12, color: Colors.black87),
          ),
          SizedBox(height: 12),
          Text(
            'By continuing, you agree to Life Tracker\'s Terms of Service and Google\'s Privacy Policy.',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4285F4),
            foregroundColor: Colors.white,
          ),
          child: const Text('Agree & Continue'),
        ),
      ],
    );
  }
}
