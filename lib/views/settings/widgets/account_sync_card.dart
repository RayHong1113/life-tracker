import 'package:flutter/material.dart';
import '../../../services/auth_service.dart';

/// Card displaying the currently signed-in account or sign-in actions for cloud sync.
class AccountSyncCard extends StatelessWidget {
  final GoogleUserInfo? currentUser;
  final VoidCallback onSignOut;
  final VoidCallback onGoogleSignInTap;
  final VoidCallback onEmailSignInTap;

  const AccountSyncCard({
    super.key,
    required this.currentUser,
    required this.onSignOut,
    required this.onGoogleSignInTap,
    required this.onEmailSignInTap,
  });

  @override
  Widget build(BuildContext context) {
    final user = currentUser;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: user != null
          ? ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFE8F0FE),
                backgroundImage:
                    user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
                child: user.photoUrl == null
                    ? const Icon(
                        Icons.account_circle,
                        color: Color(0xFF1A73E8),
                        size: 24,
                      )
                    : null,
              ),
              title: Text(
                user.displayName,
                style: const TextStyle(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                user.email,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: OutlinedButton(
                onPressed: onSignOut,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text('Sign Out', style: TextStyle(fontSize: 12)),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.cloud_sync_outlined,
                        color: Color(0xFF1A73E8),
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Account Authentication',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose an option to sign in and enable unified Cloud Sync across devices:',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onGoogleSignInTap,
                          icon: const Icon(Icons.g_mobiledata, size: 22),
                          label: const Text(
                            'Sign in with Google',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4285F4),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onEmailSignInTap,
                          icon: const Icon(Icons.email_outlined, size: 16),
                          label: const Text(
                            'Sign in with Email',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF1A73E8),
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '* By signing in, you agree to Life Tracker\'s Terms of Service and Google\'s Privacy Policy.',
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ),
    );
  }
}
