import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _emailUpdatesEnabled = false;

  @override
  void initState() {
    super.initState();
    // Refresh user data when settings screen is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.refreshUserData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          final user = authProvider.user;
          final firebaseUser = authProvider.firebaseUser;

          // Debug info
          debugPrint('🔍 Settings Screen:');
          debugPrint('   User Model: ${user?.name ?? "null"}');
          debugPrint('   Firebase User: ${firebaseUser?.email ?? "null"}');

          // Show loading if user data not yet loaded
          if (firebaseUser != null && user == null) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading user data...'),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Profile Information',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1E3F),
                  ),
                ),
                const Divider(),

                // Name
                ListTile(
                  title: const Text('Name'),
                  subtitle: Text(
                    user?.name ?? firebaseUser?.displayName ?? 'Not available',
                    style: const TextStyle(fontSize: 16),
                  ),
                  leading: const Icon(Icons.person, color: Color(0xFF1E1E3F)),
                ),

                // Email
                ListTile(
                  title: const Text('Email'),
                  subtitle: Text(
                    user?.email ?? firebaseUser?.email ?? 'Not available',
                    style: const TextStyle(fontSize: 16),
                  ),
                  leading: const Icon(Icons.email, color: Color(0xFF1E1E3F)),
                ),

                // Email Verification Status
                ListTile(
                  title: const Text('Email Verified'),
                  subtitle: Text(
                    (user?.emailVerified ?? firebaseUser?.emailVerified ?? false)
                        ? 'Yes'
                        : 'No',
                    style: const TextStyle(fontSize: 16),
                  ),
                  leading: Icon(
                    (user?.emailVerified ?? firebaseUser?.emailVerified ?? false)
                        ? Icons.check_circle
                        : Icons.warning,
                    color: (user?.emailVerified ?? firebaseUser?.emailVerified ?? false)
                        ? Colors.green
                        : Colors.red,
                  ),
                  trailing: (!(user?.emailVerified ?? firebaseUser?.emailVerified ?? true))
                      ? TextButton(
                    onPressed: () async {
                      await authProvider.resendVerificationEmail();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Verification email sent!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                    child: const Text('Resend'),
                  )
                      : null,
                ),

                // User ID (for debugging)
                if (user?.uid != null || firebaseUser?.uid != null)
                  ListTile(
                    title: const Text('User ID'),
                    subtitle: Text(
                      user?.uid ?? firebaseUser?.uid ?? 'Not available',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    leading: const Icon(Icons.fingerprint, color: Color(0xFF1E1E3F)),
                  ),

                const SizedBox(height: 30),
                const Text(
                  'App Preferences',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1E3F),
                  ),
                ),
                const Divider(),

                SwitchListTile(
                  title: const Text('Push Notifications'),
                  subtitle: const Text('Receive alerts for new messages and offers'),
                  value: _notificationsEnabled,
                  onChanged: (bool value) {
                    setState(() {
                      _notificationsEnabled = value;
                    });
                    // TODO: Implement actual notification preference saving
                  },
                  secondary: const Icon(Icons.notifications),
                  activeColor: const Color(0xFFE8B44D),
                ),

                SwitchListTile(
                  title: const Text('Email Updates'),
                  subtitle: const Text('Receive occasional news and updates'),
                  value: _emailUpdatesEnabled,
                  onChanged: (bool value) {
                    setState(() {
                      _emailUpdatesEnabled = value;
                    });
                    // TODO: Implement actual email preference saving
                  },
                  secondary: const Icon(Icons.email_outlined),
                  activeColor: const Color(0xFFE8B44D),
                ),

                const SizedBox(height: 30),

                // Refresh Button (for debugging)
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await authProvider.refreshUserData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('User data refreshed'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Data'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E1E3F),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Sign Out Button
                Center(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Sign Out'),
                          content: const Text('Are you sure you want to sign out?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true && context.mounted) {
                        await authProvider.signOut();
                      }
                    },
                    icon: const Icon(Icons.logout, color: Colors.white),
                    label: const Text('Sign Out', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}