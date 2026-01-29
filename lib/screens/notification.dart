// lib/screens/notifications_screen.dart
import 'package:car_controller/screens/drawer-screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

/// A simple data model for a notification item.
class NotificationItem {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final DateTime timestamp;

  NotificationItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.timestamp,
  });
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // Reference to your Firebase Realtime Database node
  final DatabaseReference _gpsRef =
  FirebaseDatabase.instance.ref('gps-latest');

  /// Helper to safely parse numbers from various types
  double _parseDouble(dynamic value) {
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    } else if (value is num) {
      return value.toDouble();
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Notifications',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF123500),
        elevation: 0,
      ),
      drawer: DrawerScreen(),
      body: StreamBuilder(
        stream: _gpsRef.onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          // Handle loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // Handle errors
          if (snapshot.hasError || !snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return _EmptyState(
              icon: Icons.error_outline,
              message: 'Could not load data.',
              details: 'Please check your connection.',
            );
          }

          // Data is available, process it
          final data =
          Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final double rainPercent = _parseDouble(data['rainPercent']);
          final double batteryPercent = _parseDouble(data['battPercent']);
          final now = DateTime.now();

          // Create a list of current, active alerts based on the data
          final List<NotificationItem> activeAlerts = [];

          // Condition 1: Rain detected at 100%
          if (rainPercent >= 100.0) {
            activeAlerts.add(
              NotificationItem(
                icon: Icons.water_drop,
                color: Colors.blue.shade700,
                title: 'Rain Alert',
                body:
                'Heavy rain detected ($rainPercent%). Operations may be paused for safety.',
                timestamp: now,
              ),
            );
          }

          // Condition 2: Battery is below 60%
          if (batteryPercent < 60.0) {
            activeAlerts.add(
              NotificationItem(
                icon: Icons.battery_alert,
                color: Colors.orange.shade800,
                title: 'Low Battery Warning',
                body:
                'Battery is at ${batteryPercent.toStringAsFixed(1)}%. Consider charging soon.',
                timestamp: now,
              ),
            );
          }

          // If no alerts match the criteria, show the empty state
          if (activeAlerts.isEmpty) {
            return _EmptyState(
              icon: Icons.notifications_off_outlined,
              message: 'No Notifications',
              details: 'Alerts about your vehicle will appear here.',
            );
          }

          // If there are alerts, display them in a list
          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: activeAlerts.length,
            itemBuilder: (context, index) {
              final notification = activeAlerts[index];
              return _NotificationCard(notification: notification);
            },
          );
        },
      ),
    );
  }
}

// --- Reusable Widgets ---

/// A card to display a single notification item.
class _NotificationCard extends StatelessWidget {
  final NotificationItem notification;

  const _NotificationCard({required this.notification});

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inSeconds < 5) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d, hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
      elevation: 2,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            CircleAvatar(
              radius: 22,
              backgroundColor: notification.color.withOpacity(0.15),
              child: Icon(notification.icon, color: notification.color, size: 24),
            ),
            const SizedBox(width: 16),
            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.body,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatTimestamp(notification.timestamp),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.black38,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A widget to display when there are no notifications.
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String details;

  const _EmptyState({required this.icon, required this.message, required this.details});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 20),
          Text(
            message,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            details,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}