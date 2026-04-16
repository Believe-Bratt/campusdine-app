import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  bool _biometricsEnabled = false;
  bool _twoFactorEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Security', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Authentication'),
            _buildSecurityCard([
              _buildSecurityTile(
                Icons.lock_outline,
                'Change Password',
                'Last changed 3 months ago',
                () => _showChangePasswordDialog(),
              ),
              _buildSecurityTile(
                Icons.fingerprint,
                'Biometric Login',
                'Use Face ID or Fingerprint',
                null,
                trailing: Switch(
                  value: _biometricsEnabled,
                  onChanged: (v) => setState(() => _biometricsEnabled = v),
                ),
              ),
              _buildSecurityTile(
                Icons.phonelink_lock,
                'Two-Factor Auth',
                'Add an extra layer of security',
                null,
                trailing: Switch(
                  value: _twoFactorEnabled,
                  onChanged: (v) => setState(() => _twoFactorEnabled = v),
                ),
              ),
            ]),
            const SizedBox(height: 32),
            _buildSectionHeader('Devices'),
            _buildSecurityCard([
              _buildSecurityTile(
                Icons.devices,
                'Logged in Devices',
                'Manage where you are logged in',
                () {},
              ),
            ]),
            const SizedBox(height: 32),
            _buildSectionHeader('Account Management'),
            _buildSecurityCard([
              _buildSecurityTile(
                Icons.delete_forever_outlined,
                'Delete Account',
                'Permanently remove your account and data',
                () => _showDeleteAccountDialog(),
                isDestructive: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    ).animate().fadeIn();
  }

  Widget _buildSecurityCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(children: children),
    ).animate().slideY(begin: 0.1, end: 0, duration: 400.ms);
  }

  Widget _buildSecurityTile(IconData icon, String title, String subtitle, VoidCallback? onTap, {Widget? trailing, bool isDestructive = false}) {
    return ListTile(
      leading: Icon(icon, color: isDestructive ? Colors.red : Colors.grey[700]),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, color: isDestructive ? Colors.red : Colors.black87)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: trailing ?? const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TextField(decoration: InputDecoration(labelText: 'Current Password'), obscureText: true),
            const SizedBox(height: 12),
            const TextField(decoration: InputDecoration(labelText: 'New Password'), obscureText: true),
            const SizedBox(height: 12),
            const TextField(decoration: InputDecoration(labelText: 'Confirm New Password'), obscureText: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Update')),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text('This action is permanent and cannot be undone. All your data will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
