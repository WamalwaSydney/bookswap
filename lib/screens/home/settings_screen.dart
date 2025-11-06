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
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SingleChildScrollView(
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
            ListTile(
              title: const Text('Name'),
              subtitle: Text(user?.name ?? 'N/A'),
              leading: const Icon(Icons.person),
            ),
            ListTile(
              title: const Text('Email'),
              subtitle: Text(user?.email ?? 'N/A'),
              leading: const Icon(Icons.email),
            ),
            ListTile(
              title: const Text('Email Verified'),
              subtitle: Text(user?.emailVerified == true ? 'Yes' : 'No'),
              leading: Icon(
                user?.emailVerified == true ? Icons.check_circle : Icons.warning,
                color: user?.emailVerified == true ? Colors.green : Colors.red,
              ),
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
                // Implement logic to save preference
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
                // Implement logic to save preference
              },
              secondary: const Icon(Icons.email_outlined),
              activeColor: const Color(0xFFE8B44D),
            ),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton.icon(
                onPressed: () async {
                  await authProvider.signOut();
                },
                icon: const Icon(Icons.logout, color: Colors.white),
                label: const Text('Sign Out',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
