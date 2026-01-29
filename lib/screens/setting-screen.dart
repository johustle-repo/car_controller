import 'package:car_controller/screens/abouts.dart';
import 'package:car_controller/screens/drawer-screen.dart';
import 'package:car_controller/screens/policy.dart';
import 'package:car_controller/screens/terms.dart';
import 'package:car_controller/screens/user_guidelines.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Your existing app screen imports
import '../auth/authgate.dart';
import 'change-pass.dart';
import 'dashboard.dart';
import 'edit-profile.dart';
import 'homescreen.dart';
import 'info.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // State variables for the toggle switches
  bool _isDarkMode = false;
  bool _pushNotifications = true;
  bool _emailNotifications = false;

  // --- Helper Functions ---

  /// Shows a confirmation dialog before logging out.
  Future<void> _showLogoutDialog() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      if (!mounted) return;
      await FirebaseAuth.instance.signOut();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AuthGate()),
            (route) => false,
      );
    }
  }

  /// Shows a simple message at the bottom of the screen.
  void _showSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // We create the list of setting widgets once to avoid repetition.
    final List<Widget> settingGroups = [
      _SettingsGroup(
        title: 'Account',
        children: [
          _SettingsTile(
            icon: Icons.person_outline,
            title: 'Edit Profile',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const EditProfileScreen())),
          ),
          _SettingsTile(
            icon: Icons.lock_outline,
            title: 'Change Password',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ChangePasswordScreen())),
          ),
        ],
      ),
      _SettingsGroup(
        title: 'Notifications',
        children: [
          _SettingsSwitchTile(
            icon: Icons.notifications_outlined,
            title: 'Push Notifications',
            value: _pushNotifications,
            onChanged: (value) {
              setState(() => _pushNotifications = value);
              _showSnackbar('Push notifications ${value ? "enabled" : "disabled"}');
            },
          ),
          _SettingsSwitchTile(
            icon: Icons.email_outlined,
            title: 'Email Notifications',
            value: _emailNotifications,
            onChanged: (value) {
              setState(() => _emailNotifications = value);
              _showSnackbar('Email notifications ${value ? "enabled" : "disabled"}');
            },
          ),
        ],
      ),
      // _SettingsGroup(
      //   title: 'Application',
      //   children: [
      //     _SettingsSwitchTile(
      //       icon: Icons.brightness_6_outlined,
      //       title: 'Dark Mode',
      //       value: _isDarkMode,
      //       onChanged: (value) {
      //         setState(() => _isDarkMode = value);
      //         _showSnackbar('Dark mode ${value ? "enabled" : "disabled"}');
      //       },
      //     ),
      //     _SettingsTile(
      //       icon: Icons.language_outlined,
      //       title: 'Language',
      //       subtitle: 'English',
      //       onTap: () => _showSnackbar('Show language selection'),
      //     ),
      //     _SettingsTile(
      //       icon: Icons.delete_sweep_outlined,
      //       title: 'Clear Cache',
      //       onTap: () => _showSnackbar('Cache cleared'),
      //     ),
      //   ],
      // ),
      _SettingsGroup(
        title: 'More',
        children: [
          _SettingsTile(
            icon: Icons.info_outline,
            title: 'About Us',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context)=>AboutUsPage()))
          ),
          _SettingsTile(
            icon: Icons.policy_outlined,
            title: 'Privacy Policy',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context)=>PrivacyPolicyPage()))
          ),
          _SettingsTile(
            icon: Icons.verified_user_outlined,
            title: 'User Guidelines',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const UserGuidelinesPage())),
          ),
        ],
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Settings',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF123500),
        elevation: 0,
      ),
      drawer: DrawerScreen(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          const double wideLayoutThreshold = 700;
          if (constraints.maxWidth < wideLayoutThreshold) {
            return _buildNarrowLayout(settingGroups);
          } else {
            return _buildWideLayout(settingGroups);
          }
        },
      ),
    );
  }

  /// Builds a single-column layout for narrow screens (phones).
  Widget _buildNarrowLayout(List<Widget> groups) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      children: [
        ...groups,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
          child: OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
            onPressed: _showLogoutDialog,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 14.0),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
            ),
          ),
        ),
      ],
    );
  }

  /// Builds a two-column layout for wide screens (tablets, web).
  Widget _buildWideLayout(List<Widget> groups) {
    final List<Widget> leftColumnGroups = groups.sublist(0, 2);
    final List<Widget> rightColumnGroups = groups.sublist(2);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
            children: leftColumnGroups,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
            children: [
              ...rightColumnGroups,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                  onPressed: _showLogoutDialog,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// --- Reusable Custom Widgets ---

class _SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SettingsGroup({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: GoogleFonts.poppins(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8.0),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  const _SettingsTile({required this.icon, required this.title, this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey.shade700),
      title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
      subtitle: subtitle != null ? Text(subtitle!, style: GoogleFonts.inter()) : null,
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SettingsSwitchTile({required this.icon, required this.title, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: Colors.grey.shade700),
      title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
      value: value,
      onChanged: onChanged,
      activeColor: const Color(0xFF123500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
    );
  }
}