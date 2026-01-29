import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TermsServicePage extends StatefulWidget {
  final String userId;

  const TermsServicePage({super.key, required this.userId});

  @override
  State<TermsServicePage> createState() => _TermsServicePageState();
}

class _TermsServicePageState extends State<TermsServicePage> {
  // The specific Dark Green branding
  static const Color brandColor = Color(0xFF123500);

  bool _isLoading = false;

  // Function to save acceptance to Firestore
  Future<void> _acceptTerms() async {
    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .set({
        'terms_accepted': true,
        'terms_accepted_at': FieldValue.serverTimestamp(),
        'terms_version': '1.0', // Good for tracking which version they signed
      }, SetOptions(merge: true));

      // The AuthGate will automatically listen to this change and redirect to Dashboard.

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Terms of Service'),
        backgroundColor: brandColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        automaticallyImplyLeading: false, // Prevents going back without accepting
      ),
      body: Column(
        children: [
          // --- SCROLLABLE TEXT AREA ---
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ECOMOW – Terms of Service',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: brandColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'By using the ECOMOW app, you agree to the following:',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const Divider(height: 40, thickness: 1.5),

                  // 1. Use at Your Own Risk
                  _buildSection(
                    title: 'Use at Your Own Risk',
                    content: 'ECOMOW allows you to control and monitor your smart mower. You are fully responsible for safe operation and any damage or accidents that may occur.',
                    icon: Icons.warning_amber_rounded,
                  ),

                  // 2. Proper Usage
                  _buildSection(
                    title: 'Proper Usage',
                    content: 'Use the app only for controlling the mower as intended. Huwag gamitin sa ilegal, mapanira, o delikadong paraan.',
                    icon: Icons.check_circle_outline,
                  ),

                  // 3. Data Use
                  _buildSection(
                    title: 'Data Use',
                    content: 'The app may collect basic device, mower status, and location data only for system functionality. We do not collect personal information.',
                    icon: Icons.data_usage,
                  ),

                  // 4. No Liability
                  _buildSection(
                    title: 'No Liability',
                    content: 'The developers are not liable for injuries, property damage, or misuse of the mower or the app.',
                    icon: Icons.gavel,
                  ),

                  // 5. Updates
                  _buildSection(
                    title: 'Updates',
                    content: 'Using the app means you accept any future updates or changes to these terms.',
                    icon: Icons.update,
                  ),

                  const SizedBox(height: 20),

                  // DISCLAIMER BOX
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Icon(Icons.error_outline, color: Colors.red),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'If you do not agree with these terms, please stop using the ECOMOW app.',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // --- FIXED BOTTOM BUTTON ---
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isLoading ? null : _acceptTerms,
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'I AGREE & CONTINUE',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widget for consistent text formatting
  Widget _buildSection({
    required String title,
    required String content,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: brandColor, size: 24),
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