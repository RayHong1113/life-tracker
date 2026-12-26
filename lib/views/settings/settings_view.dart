import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/activity_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/auth_service.dart';
import '../../services/firebase_service.dart';
import 'manage_categories_screen.dart';
import 'manage_excluded_days_screen.dart';
import 'manage_labels_screen.dart';
import 'widgets/account_sync_card.dart';
import 'widgets/email_auth_dialog.dart';
import 'widgets/google_consent_dialog.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  @override
  void initState() {
    super.initState();
    AuthService.instance.init().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _refreshLocalDataAfterAuth({bool pullFromCloud = false}) async {
    final provider = Provider.of<ActivityProvider>(context, listen: false);
    final settingsProvider =
        Provider.of<SettingsProvider>(context, listen: false);
    if (pullFromCloud) {
      await FirebaseService.instance
          .pullCloudFirestoreToLocal(isAccountSwitch: true);
    }
    await provider.fetchCategories();
    await provider.fetchLabels();
    await provider.fetchActivities();
    await settingsProvider.loadSettings();
    if (mounted) setState(() {});
  }

  Future<void> _exportBackupFile() async {
    try {
      final provider = Provider.of<ActivityProvider>(context, listen: false);
      final file = await provider.exportBackupToFile();

      if (!mounted) return;
      final fileName = file.path.split('/').last.split('\\').last;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup saved to: $fileName'),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Share',
            textColor: Colors.white,
            onPressed: () {
              Share.shareXFiles(
                [XFile(file.path)],
                text: 'Life Tracker Backup File',
              );
            },
          ),
          backgroundColor: const Color(0xFF188038),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _importBackupFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.any);
      final filePath = result?.files.single.path;
      if (filePath == null || !mounted) return;

      final provider = Provider.of<ActivityProvider>(context, listen: false);
      final settingsProvider =
          Provider.of<SettingsProvider>(context, listen: false);
      final count = await provider.importBackupFromFilePath(filePath);
      await settingsProvider.loadSettings();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully restored $count records from file!'),
          backgroundColor: const Color(0xFF188038),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Restore from file failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final agreed = await GoogleConsentDialog.show(context);
    if (!agreed || !mounted) return;

    try {
      final user = await AuthService.instance.signInWithGoogle();
      if (user != null && mounted) {
        await _refreshLocalDataAfterAuth(pullFromCloud: true);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Welcome, ${user.displayName}! Google Cloud Sync active.',
            ),
            backgroundColor: const Color(0xFF188038),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Google Play Services unavailable on this device. Switching to Account Sign In.',
          ),
          backgroundColor: Colors.orange.shade800,
          duration: const Duration(seconds: 3),
        ),
      );
      await _handleEmailSignIn();
    }
  }

  Future<void> _handleEmailSignIn() async {
    final result = await EmailAuthDialog.show(context);
    if (result == null || !mounted) return;

    await _refreshLocalDataAfterAuth(pullFromCloud: true);
    if (!mounted) return;

    final snackMsg = result.isSignUp
        ? 'Account created! Firebase verification email sent to ${result.user.email}.'
        : 'Welcome, ${result.user.displayName}! Cloud sync enabled.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(snackMsg),
        backgroundColor: const Color(0xFF188038),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _handleSignOut() async {
    await AuthService.instance.signOut();
    if (!mounted) return;
    await _refreshLocalDataAfterAuth();
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required Color avatarColor,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: avatarColor,
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: Colors.grey),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }

  void _pushScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
        children: [
          _buildSectionHeader('ACCOUNT & CLOUD SYNC'),
          AccountSyncCard(
            currentUser: AuthService.instance.currentUser,
            onSignOut: _handleSignOut,
            onGoogleSignInTap: _handleGoogleSignIn,
            onEmailSignInTap: _handleEmailSignIn,
          ),
          const SizedBox(height: 16),
          _buildSectionHeader('DATA BACKUP & RESTORE'),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 1,
            child: _buildSettingsTile(
              avatarColor: const Color(0xFFE6F4EA),
              icon: Icons.drive_folder_upload,
              iconColor: const Color(0xFF188038),
              title: 'Export Backup File',
              subtitle: 'Save .json backup file directly to Downloads',
              onTap: _exportBackupFile,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 1,
            child: _buildSettingsTile(
              avatarColor: const Color(0xFFFEF7E0),
              icon: Icons.file_open,
              iconColor: const Color(0xFFF9AB00),
              title: 'Restore From File',
              subtitle:
                  'Pick a .json backup file from phone storage to restore',
              onTap: _importBackupFromFile,
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionHeader('APP CONFIGURATION'),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 1,
            child: Column(
              children: [
                _buildSettingsTile(
                  avatarColor: const Color(0xFFE8F0FE),
                  icon: Icons.category_outlined,
                  iconColor: const Color(0xFF1A73E8),
                  title: 'Manage Categories',
                  subtitle: 'Add, edit icons, or change category colors',
                  onTap: () => _pushScreen(const ManageCategoriesScreen()),
                ),
                const Divider(height: 1),
                _buildSettingsTile(
                  avatarColor: const Color(0xFFE8F0FE),
                  icon: Icons.label_outlined,
                  iconColor: const Color(0xFF1A73E8),
                  title: 'Manage Labels',
                  subtitle: 'Create Spendee-style tags with emojis & colors',
                  onTap: () => _pushScreen(const ManageLabelsScreen()),
                ),
                const Divider(height: 1),
                _buildSettingsTile(
                  avatarColor: const Color(0xFFFCE8E6),
                  icon: Icons.event_busy_outlined,
                  iconColor: const Color(0xFFD93025),
                  title: 'Excluded Days',
                  subtitle:
                      'Exclude forgotten days from daily average calculations',
                  onTap: () => _pushScreen(const ManageExcludedDaysScreen()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
