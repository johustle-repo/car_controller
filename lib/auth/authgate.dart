import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Import your screens
import '../screens/homescreen.dart';
import '../screens/terms.dart';
import 'login.dart';
import 'verify_email.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        // 1. Auth Loading State
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;

        // 2. User is NOT logged in -> Show Login Page
        if (user == null) {
          return const LoginPage();
        }

        // 3. User is logged in but Email NOT verified -> Show Verify Page
        // (Comment this block out if you want to disable email verification for now)
        if (!user.emailVerified) {
          return const VerifyEmailPage();
        }

        // 4. User is logged in & verified -> Check Firestore for Terms
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, termsSnapshot) {

            // Handle Firestore loading/errors
            if (termsSnapshot.hasError) {
              return const Scaffold(body: Center(child: Text("Error loading user data")));
            }
            if (termsSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            // Check if 'terms_accepted' is true in the database
            bool termsAccepted = false;
            if (termsSnapshot.hasData && termsSnapshot.data!.exists) {
              final data = termsSnapshot.data!.data() as Map<String, dynamic>?;
              termsAccepted = data?['terms_accepted'] ?? false;
            }

            // 5. Routing Logic
            if (termsAccepted) {
              return const HomeScreen(); // SUCCESS: Go to Dashboard
            } else {
              return TermsServicePage(userId: user.uid); // MUST accept terms first
            }
          },
        );
      },
    );
  }
}