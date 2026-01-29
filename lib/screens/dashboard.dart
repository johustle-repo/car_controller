// lib/screens/dashboard.dart
import 'package:car_controller/screens/drawer-screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

// A simple data model for a notification item.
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

class CarDashboardScreen extends StatefulWidget {
  const CarDashboardScreen({super.key});

  @override
  State<CarDashboardScreen> createState() => _CarDashboardScreenState();
}

class _CarDashboardScreenState extends State<CarDashboardScreen> {
  final DatabaseReference _gpsRef = FirebaseDatabase.instance.ref('gps-latest');

  // Helper to safely parse numbers
  double _parseDouble(dynamic value) {
    if (value is String) return double.tryParse(value) ?? 0.0;
    if (value is num) return value.toDouble();
    return 0.0;
  }

  int _parseInt(dynamic value) {
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Car Controller Dashboard',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF123500),
        elevation: 0,
        centerTitle: true,
      ),
      drawer: DrawerScreen(),
      body: StreamBuilder(
        stream: _gpsRef.onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return const Center(
                child: Text('Waiting for data...',
                    style: TextStyle(color: Colors.white70)));
          }

          final data = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final now = DateTime.now();

          // --- DATA PARSING ---
          final double speed = _parseDouble(data['speedKmph']);
          final double batteryPercent = _parseDouble(data['battPercent']);
          final double batteryVoltage = _parseDouble(data['battVoltage']);
          final double batteryCurrent = _parseDouble(data['battCurrent_mA']);
          final int satellites = _parseInt(data['satellites']);

          final double leftMotorTemp = _parseDouble(data['leftMotorTemp']);
          final double rightMotorTemp = _parseDouble(data['rightMotorTemp']);

          final int rainRaw = _parseInt(data['rainRaw']);
          final double rainPercent = _parseDouble(data['rainPercent']);
          final String timestamp = data['timestamp'] ?? 'N/A';
          final double latitude = _parseDouble(data['lat']);
          final double longitude = _parseDouble(data['lng']);

          // --- CALCULATED DATA ---
          // Calculate Power (Watts) = Voltage (V) * Current (A)
          // We divide mA by 1000 to get Amps
          final double powerWatts = (batteryVoltage * (batteryCurrent / 1000.0)).abs();

          // --- ALERT LOGIC ---
          final List<NotificationItem> activeAlerts = [];
          Color? batteryAlertColor;
          Color? rainAlertColor;
          Color? motorAlertColor;

          if (rainPercent >= 80.0) {
            rainAlertColor = Colors.blue.shade400;
            activeAlerts.add(NotificationItem(
              icon: Icons.water_drop,
              color: rainAlertColor,
              title: 'Rain Alert',
              body: 'Heavy rain detected (${rainPercent.toStringAsFixed(0)}% | Raw: $rainRaw).',
              timestamp: now,
            ));
          }

          if (batteryPercent < 60.0) {
            batteryAlertColor = Colors.orange.shade800;
            activeAlerts.add(NotificationItem(
              icon: Icons.battery_alert,
              color: batteryAlertColor,
              title: 'Low Battery Warning',
              body: 'Battery is at ${batteryPercent.toStringAsFixed(1)}%.',
              timestamp: now,
            ));
          }

          if (leftMotorTemp > 60.0 || rightMotorTemp > 60.0) {
            motorAlertColor = Colors.redAccent;
            activeAlerts.add(NotificationItem(
              icon: Icons.thermostat_outlined,
              color: motorAlertColor,
              title: 'Overheat Warning',
              body: 'Check motor temperatures immediately.',
              timestamp: now,
            ));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                if (activeAlerts.isNotEmpty)
                  ...activeAlerts.map((alert) => _AlertBanner(notification: alert)).toList(),

                _Speedometer(speed: speed),
                const SizedBox(height: 16),

                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.2,
                  children: [
                    _InfoCard(
                      icon: Icons.battery_charging_full,
                      title: 'Battery',
                      value: '${batteryPercent.toStringAsFixed(1)}%',
                      subtitle: 'Capacity', // Simplified subtitle since voltage is now in Power card
                      iconColor: Colors.greenAccent,
                      alertColor: batteryAlertColor,
                    ),
                    _InfoCard(
                      icon: Icons.satellite_alt,
                      title: 'GPS Signal',
                      value: '$satellites',
                      subtitle: 'Satellites',
                      iconColor: Colors.cyanAccent,
                    ),
                    _InfoCard(
                      icon: Icons.settings_input_component,
                      title: 'Left Motor',
                      value: '${leftMotorTemp.toStringAsFixed(1)}°C',
                      subtitle: 'Temperature',
                      iconColor: Colors.orangeAccent,
                      alertColor: leftMotorTemp > 60 ? Colors.red : null,
                    ),
                    _InfoCard(
                      icon: Icons.settings_input_component,
                      title: 'Right Motor',
                      value: '${rightMotorTemp.toStringAsFixed(1)}°C',
                      subtitle: 'Temperature',
                      iconColor: Colors.orangeAccent,
                      alertColor: rightMotorTemp > 60 ? Colors.red : null,
                    ),
                    _InfoCard(
                      icon: Icons.water_drop,
                      title: 'Rain Sensor',
                      value: '${rainPercent.toStringAsFixed(0)}%',
                      subtitle: 'Raw: $rainRaw',
                      iconColor: Colors.lightBlueAccent,
                      alertColor: rainAlertColor,
                    ),
                    // --- NEW 6TH CARD: POWER DRAW ---
                    _InfoCard(
                      icon: Icons.flash_on,
                      title: 'Power Draw',
                      value: '${powerWatts.toStringAsFixed(1)} W',
                      subtitle: '${batteryVoltage.toStringAsFixed(1)}V  ${batteryCurrent.toStringAsFixed(0)}mA',
                      iconColor: Colors.yellowAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _GpsLocationCard(lat: latitude, lng: longitude, timestamp: timestamp),
              ],
            ),
          );
        },
      ),
    );
  }
}

// --- Supporting Widgets ---

class _AlertBanner extends StatelessWidget {
  final NotificationItem notification;
  const _AlertBanner({required this.notification});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: notification.color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: notification.color, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(notification.icon, color: notification.color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
                Text(
                  notification.body,
                  style: GoogleFonts.inter(
                      color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Speedometer extends StatelessWidget {
  const _Speedometer({required this.speed});
  final double speed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF123500),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SfRadialGauge(
        axes: <RadialAxis>[
          RadialAxis(
            minimum: 0,
            maximum: 100,
            showLabels: false,
            showTicks: false,
            axisLineStyle: const AxisLineStyle(
              thickness: 0.2,
              cornerStyle: CornerStyle.bothCurve,
              color: Colors.green,
              thicknessUnit: GaugeSizeUnit.factor,
            ),
            pointers: <GaugePointer>[
              RangePointer(
                value: speed,
                cornerStyle: CornerStyle.bothCurve,
                width: 0.2,
                sizeUnit: GaugeSizeUnit.factor,
                gradient: const SweepGradient(
                  colors: <Color>[Colors.cyanAccent, Colors.pinkAccent],
                  stops: <double>[0.25, 0.75],
                ),
              ),
              MarkerPointer(
                value: speed,
                markerType: MarkerType.invertedTriangle,
                color: Colors.white,
              )
            ],
            annotations: <GaugeAnnotation>[
              GaugeAnnotation(
                widget: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      speed.toStringAsFixed(1),
                      style: GoogleFonts.poppins(
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'km/h',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                angle: 90,
                positionFactor: 0.1,
              )
            ],
          )
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.iconColor,
    this.alertColor,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Color iconColor;
  final Color? alertColor;

  @override
  Widget build(BuildContext context) {
    final finalIconColor = alertColor ?? iconColor;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF123500),
        borderRadius: BorderRadius.circular(16),
        border: alertColor != null ? Border.all(color: alertColor!, width: 1.5) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: finalIconColor, size: 32),
          const Spacer(),
          Text(
            title,
            style: GoogleFonts.poppins(
                color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
                color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _GpsLocationCard extends StatelessWidget {
  const _GpsLocationCard({
    required this.lat,
    required this.lng,
    required this.timestamp,
  });

  final double lat;
  final double lng;
  final String timestamp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF123500),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Last Known Location',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.pinkAccent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lat: ${lat.toStringAsFixed(6)}, Lng: ${lng.toStringAsFixed(6)}',
                  style: GoogleFonts.sourceCodePro(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 20),
          Row(
            children: [
              const Icon(Icons.timer, color: Colors.white54, size: 16),
              const SizedBox(width: 8),
              Text(
                'Updated: $timestamp',
                style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12),
              ),
            ],
          )
        ],
      ),
    );
  }
}