import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import 'about_page.dart';

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({super.key});
  @override
  _AccountSettingsPageState createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  final TextEditingController _nameController = TextEditingController();
  bool _isUpdating = false;
  bool _isActionInProgress = false;

  // --- Theme Colors ---
  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _nameController.text = currentUser?.displayName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _showConfirmationDialog({
    required String title,
    required String content,
    required VoidCallback onConfirm,
    bool isDestructive = false,
  }) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: isDestructive ? Colors.red : _primaryGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(content),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isDestructive ? Colors.red : _primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Confirm'),
              onPressed: () {
                Navigator.of(context).pop();
                onConfirm();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showChangeNameDialog() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Change Display Name',
            style: TextStyle(color: _primaryGreen, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: _nameController,
            decoration: InputDecoration(
              hintText: "Enter new name",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _primaryGreen, width: 2),
              ),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () async {
                if (_nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Name cannot be empty.")),
                  );
                  return;
                }
                setState(() => _isUpdating = true);
                Navigator.pop(context);
                try {
                  await userProvider.updateUsername(
                    _nameController.text.trim(),
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text(
                          "Display name updated successfully.",
                        ),
                        backgroundColor: _primaryGreen,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Failed to update name: $e")),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() => _isUpdating = false);
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleChangePassword() async {
    if (currentUser?.email == null) return;

    await _showConfirmationDialog(
      title: 'Reset Password',
      content:
          'A password reset link will be sent to ${currentUser!.email}. Do you want to continue?',
      onConfirm: () async {
        setState(() => _isActionInProgress = true);
        try {
          await FirebaseAuth.instance.sendPasswordResetEmail(
            email: currentUser!.email!,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text("Password reset link sent to your email."),
                backgroundColor: _primaryGreen,
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text("Failed to send link: $e")));
          }
        } finally {
          if (mounted) {
            setState(() => _isActionInProgress = false);
          }
        }
      },
    );
  }

  Future<void> _handleDeleteAccount() async {
    await _showConfirmationDialog(
      title: 'Delete Account',
      content:
          'This action is permanent and cannot be undone. Are you sure you want to delete your account?',
      isDestructive: true,
      onConfirm: () async {
        setState(() => _isActionInProgress = true);
        try {
          await currentUser?.delete();
          if (mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        } on FirebaseAuthException catch (e) {
          if (mounted) {
            String message = "An error occurred.";
            if (e.code == 'requires-recent-login') {
              message =
                  'This operation is sensitive and requires recent authentication. Please log out and log back in before trying again.';
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message), backgroundColor: Colors.red),
            );
          }
        } finally {
          if (mounted) {
            setState(() => _isActionInProgress = false);
          }
        }
      },
    );
  }

  Widget _buildCustomHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryGreen, _accentTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Account Settings',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: (iconColor ?? _primaryGreen).withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor ?? _primaryGreen),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: textColor ?? Colors.black87,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey[600], fontSize: 12),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 16,
        color: Colors.grey,
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: _lightBackground,
      body: Column(
        children: [
          _buildCustomHeader(),
          Expanded(
            child:
                _isActionInProgress
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                      padding: const EdgeInsets.all(20.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _buildSettingTile(
                              icon: Icons.badge_rounded,
                              title: 'Display Name',
                              subtitle:
                                  _isUpdating
                                      ? "Updating..."
                                      : (userProvider.user?.name ??
                                          currentUser?.displayName ??
                                          'No name set'),
                              onTap: _showChangeNameDialog,
                            ),
                            Divider(
                              height: 1,
                              color: Colors.grey.withOpacity(0.2),
                            ),
                            _buildSettingTile(
                              icon: Icons.email_rounded,
                              title: 'Email',
                              subtitle:
                                  currentUser?.email ?? 'No email associated',
                              onTap: () {}, // No action for email usually
                            ),
                            Divider(
                              height: 1,
                              color: Colors.grey.withOpacity(0.2),
                            ),
                            _buildSettingTile(
                              icon: Icons.lock_reset_rounded,
                              title: 'Reset Password',
                              subtitle: 'Send a password reset link',
                              onTap: _handleChangePassword,
                            ),
                            Divider(
                              height: 1,
                              color: Colors.grey.withOpacity(0.2),
                            ),
                            _buildSettingTile(
                              icon: Icons.delete_forever_rounded,
                              iconColor: Colors.red[400],
                              textColor: Colors.red[700],
                              title: 'Delete Account',
                              subtitle: 'Permanently delete your account',
                              onTap: _handleDeleteAccount,
                            ),
                          ],
                        ),
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  _SettingsState createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool _isLoggingOut = false;

  // --- Theme Colors ---
  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
  }

  Future<void> _showConfirmationDialog({
    required String title,
    required String content,
    required VoidCallback onConfirm,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: title == 'Log Out' ? Colors.red : _primaryGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(content),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    title == 'Log Out' ? Colors.red : _primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                onConfirm();
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _resetOnboarding() async {
    await _showConfirmationDialog(
      title: 'Reset Tutorial',
      content: 'Are you sure you want to see all app tutorials again?',
      onConfirm: () async {
        final prefs = await SharedPreferences.getInstance();
        // FORCE RELOAD to ensure synchronization
        await prefs.reload();

        await prefs.setBool('showOnboarding', true);
        await prefs.setBool('showFocusModeOnboarding', true);

        // UPDATED: Now resets both specific reviewer tutorial keys
        await prefs.setBool('showPersonalReviewerOnboarding', true);
        await prefs.setBool('showGroupReviewerOnboarding', true);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('All app tutorials have been reset.'),
              duration: const Duration(seconds: 3),
              backgroundColor: _primaryGreen,
            ),
          );
        }
      },
    );
  }

  Future<void> _showHelpDialog() async {
    return showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Help & Support',
              style: TextStyle(
                color: _primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Text(
              'For assistance, please contact our support team at:\n\nsyncedinapp@gmail.com',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Close', style: TextStyle(color: _primaryGreen)),
              ),
            ],
          ),
    );
  }

  Future<void> _handleLogout() async {
    await _showConfirmationDialog(
      title: 'Log Out',
      content: 'Are you sure you want to log out?',
      onConfirm: () async {
        if (!mounted) return;
        setState(() {
          _isLoggingOut = true;
        });

        try {
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error signing out: ${e.toString()}')),
            );
          }
        } finally {
          if (mounted && FirebaseAuth.instance.currentUser != null) {
            setState(() {
              _isLoggingOut = false;
            });
          }
        }
      },
    );
  }

  Widget _buildCustomHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryGreen, _accentTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  if (!_isLoggingOut && Navigator.canPop(context)) {
                    Navigator.of(context).pop();
                  }
                },
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Settings',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _primaryGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _primaryGreen),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey[600], fontSize: 12),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 16,
        color: Colors.grey,
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      body: Column(
        children: [
          _buildCustomHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildSettingTile(
                          icon: Icons.replay_circle_filled_rounded,
                          title: 'Reset Tutorial',
                          subtitle: 'Show all app tutorials again',
                          onTap: _isLoggingOut ? null : _resetOnboarding,
                        ),
                        Divider(height: 1, color: Colors.grey.withOpacity(0.2)),
                        _buildSettingTile(
                          icon: Icons.account_circle_rounded,
                          title: 'Account Settings',
                          subtitle: 'Manage your account information',
                          onTap:
                              _isLoggingOut
                                  ? null
                                  : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder:
                                            (context) =>
                                                const AccountSettingsPage(),
                                      ),
                                    );
                                  },
                        ),
                        Divider(height: 1, color: Colors.grey.withOpacity(0.2)),
                        _buildSettingTile(
                          icon: Icons.help_rounded,
                          title: 'Help',
                          subtitle: 'Get support or contact us',
                          onTap: _isLoggingOut ? null : _showHelpDialog,
                        ),
                        Divider(height: 1, color: Colors.grey.withOpacity(0.2)),
                        _buildSettingTile(
                          icon: Icons.info_rounded,
                          title: 'About',
                          subtitle: 'Learn more about this app',
                          onTap:
                              _isLoggingOut
                                  ? null
                                  : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => const AboutPage(),
                                      ),
                                    );
                                  },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  _isLoggingOut
                      ? CircularProgressIndicator(color: _primaryGreen)
                      : SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.red,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Colors.red.shade100),
                            ),
                          ),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text(
                            'LOG OUT',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          onPressed: _handleLogout,
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
