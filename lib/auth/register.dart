// lib/auth/register.dart
import 'package:car_controller/auth/verify_email.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'login.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();

  bool loading = false;
  bool showPass = false;
  bool showConfirm = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!formKey.currentState!.validate()) return;

    final n = name.text.trim();
    final e = email.text.trim();
    final p = password.text;

    setState(() {
      loading = true;
      error = null;
    });
    try {
      // 1) Create auth user
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: e,
        password: p,
      );

      // 2) Update display name
      await cred.user?.updateDisplayName(n);

      // 3) Save profile in Firestore
      final uid = cred.user!.uid;
      final users = FirebaseFirestore.instance.collection('users');
      await users.doc(uid).set({
        'uid': uid,
        'name': n,
        'email': e,
        'role': 'user', // default role
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'emailVerified': false,
      }, SetOptions(merge: true));

      // 4) Send verify email
      await cred.user?.sendEmailVerification();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created. Check your inbox to verify.')),
      );

      // Go to VerifyEmail and clear back stack
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const VerifyEmailPage()),
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message);
    } on FirebaseException catch (e) {
      setState(() => error = e.message);
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final cs = base.colorScheme;

    // Local “smaller text” theme just for this screen
    final smallTheme = base.copyWith(
      textTheme: base.textTheme.apply(fontSizeFactor: 0.90), // tweak to 0.85 if you want tinier
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        labelStyle: const TextStyle(fontSize: 12),
        hintStyle: const TextStyle(fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: const TextStyle(fontSize: 12)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 1,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );

    return Theme(
      data: smallTheme,
      child: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Card(
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Image.asset("images/logo.png", height: 160, fit: BoxFit.contain),
                      const SizedBox(height: 6),
                      const Center(
                        child: Text(
                          'Let’s get you set up',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Form(
                        key: formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: name,
                              decoration: const InputDecoration(
                                labelText: 'Full name',
                                prefixIcon: Icon(Icons.person_outline, size: 18),
                              ),
                              validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.mail_outline, size: 18),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Email is required';
                                final s = v.trim();
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(s)) {
                                  return 'Enter a valid email';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: password,
                              obscureText: !showPass,
                              decoration: InputDecoration(
                                labelText: 'Password (min 6 chars)',
                                prefixIcon: const Icon(Icons.lock_outline, size: 18),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => showPass = !showPass),
                                  icon: Icon(
                                    showPass ? Icons.visibility : Icons.visibility_off,
                                    size: 18,
                                  ),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Password is required';
                                if (v.length < 6) return 'At least 6 characters';
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: confirm,
                              obscureText: !showConfirm,
                              decoration: InputDecoration(
                                labelText: 'Confirm password',
                                prefixIcon:
                                const Icon(Icons.lock_person_outlined, size: 18),
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => showConfirm = !showConfirm),
                                  icon: Icon(
                                    showConfirm ? Icons.visibility : Icons.visibility_off,
                                    size: 18,
                                  ),
                                ),
                              ),
                              validator: (v) =>
                              (v != password.text) ? 'Passwords do not match' : null,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),
                      if (error != null) ...[
                        Text(error!, style: TextStyle(color: cs.error, fontSize: 12)),
                        const SizedBox(height: 6),
                      ],

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: loading ? null : _register,
                          child: loading
                              ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                              : const Text('Create account'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'We’ll email a verification link before enabling rover controls.',
                        style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                      const Divider(height: 24),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: loading
                              ? null
                              : () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const LoginPage()),
                            );
                          },
                          child: const Text('Sign in to your account'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
