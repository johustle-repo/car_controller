import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  bool sending = false;
  bool checking = false;
  String? error;

  static const int _cooldownSecs = 30;
  int _left = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _left = _cooldownSecs);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) {
        t.cancel();
        setState(() => _left = 0);
      } else {
        setState(() => _left -= 1);
      }
    });
  }

  Future<void> _sendVerification() async {
    setState(() { sending = true; error = null; });
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification email sent!')),
      );
      _startCooldown();
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _checkVerified() async {
    setState(() { checking = true; error = null; });
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      final verified = FirebaseAuth.instance.currentUser?.emailVerified ?? false;
      if (verified && mounted) {
        Navigator.of(context).maybePop(); // AuthGate will route to Home
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Email verified!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not verified yet, check your inbox.')),
        );
      }
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> _openEmailApp() async {
    final mailto = Uri.parse('mailto:');
    if (await canLaunchUrl(mailto)) {
      await launchUrl(mailto);
    } else {
      await launchUrl(Uri.parse('https://mail.google.com'),
          mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.mark_email_read, size: 72, color: cs.primary),
                    const SizedBox(height: 16),
                    Text(
                      "Verify your email",
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "We sent a verification link to\n$email",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),

                    // Buttons stacked
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: (sending || _left > 0) ? null : _sendVerification,
                          icon: const Icon(Icons.refresh),
                          label: Text(
                            _left > 0 ? "Resend in $_left s" : "Resend email",
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: checking ? null : _checkVerified,
                          child: checking
                              ? const SizedBox(
                              height: 20, width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text("I have verified, check now"),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _openEmailApp,
                          icon: const Icon(Icons.mail_outline),
                          label: const Text("Open email app"),
                        ),
                      ],
                    ),

                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(error!, style: TextStyle(color: cs.error)),
                    ],

                    const SizedBox(height: 24),
                    const Divider(),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Having trouble?",
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: const [
                        Icon(Icons.mark_email_unread, size: 18),
                        SizedBox(width: 8),
                        Expanded(child: Text("Check Spam/Promotions folders.")),
                      ],
                    ),
                    Row(
                      children: const [
                        Icon(Icons.refresh, size: 18),
                        SizedBox(width: 8),
                        Expanded(child: Text("Wait a few seconds, then tap 'check now'.")),
                      ],
                    ),
                    Row(
                      children: const [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Expanded(child: Text("Email typo? Sign out and sign up again.")),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
