import 'package:flutter/material.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const Color brandColor = Color(0xFF123500);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50], // Light background
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: brandColor,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const Center(
              child: Icon(Icons.security, size: 60, color: brandColor),
            ),
            const SizedBox(height: 20),
            const Text(
              'ECOMOW – Privacy Policy',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: brandColor,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Your privacy is important to us. We believe in transparency and minimal data collection.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const Divider(height: 40),

            // 1. Data Collection Section
            _buildPolicySection(
              title: 'Data Collection',
              content:
              'ECOMOW collects only the data needed to operate the mower, such as device info, mower status, and location.',
              icon: Icons.data_usage,
            ),

            // 2. Personal Info & Sharing Section
            _buildPolicySection(
              title: 'Personal Information',
              content:
              'We do not collect personal information or share your data with anyone.',
              icon: Icons.person_off,
            ),

            // 3. Usage Section
            _buildPolicySection(
              title: 'How Data is Used',
              content:
              'All collected data is used only for control, monitoring, and improving app performance.',
              icon: Icons.build_circle_outlined,
            ),

            // 4. Agreement
            Container(
              margin: const EdgeInsets.only(top: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: brandColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: brandColor.withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.check_circle, color: brandColor),
                  SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      'By using the app, you agree to this policy.',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: brandColor,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
            Center(
              child: Text(
                'Last Updated: November 2025',
                style: TextStyle(color: Colors.grey[400], fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper Widget for consistent formatting
  Widget _buildPolicySection({
    required String title,
    required String content,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 5,
                )
              ],
            ),
            child: Icon(icon, color: brandColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}