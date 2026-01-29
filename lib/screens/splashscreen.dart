import 'dart:async';
import 'package:flutter/material.dart';
import '../auth/authgate.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});


  @override
  State<SplashScreen> createState() => _SplashScreenState();
}


class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthGate()),
      );
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('images/logo.png', height: 160, fit: BoxFit.contain),
            SizedBox(height: 16),
            // Text('Rover Controller',
            //     style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}