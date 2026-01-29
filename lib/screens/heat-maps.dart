import 'dart:async';
import 'package:car_controller/screens/drawer-screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'history.dart';

class PathScreen extends StatefulWidget {
  const PathScreen({super.key});

  @override
  State<PathScreen> createState() => _PathScreenState();
}

class _PathScreenState extends State<PathScreen> {
  final DatabaseReference _scansRef = FirebaseDatabase.instance.ref('gps-scans');
  final DatabaseReference _historyRef = FirebaseDatabase.instance.ref('path-history');

  // Default center (Pangasinan area based on previous context, or generic)
  final LatLng _initialCenter = const LatLng(16.026, 120.225);
  final MapController _mapController = MapController();
  final Distance _distanceCalculator = const Distance(); // Helper for accuracy calculations

  List<LatLng> _pathPoints = [];
  bool _isDrawingPath = false;
  bool _autoCenter = true; // Toggle to stop map from jumping if user wants to look around
  StreamSubscription<DatabaseEvent>? _gpsSubscription;
  DateTime? _pathStartTime;

  final Set<String> _processedKeys = {};

  // ACCURACY SETTING: Minimum meters the car must move to register a new point.
  // This prevents the "scribble" effect when the car is stopped but GPS is drifting.
  final double _minMoveThresholdMeters = 4.0;

  double _parseDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }

  void _startPathTracking() {
    setState(() {
      _isDrawingPath = true;
      _pathPoints.clear();
      _processedKeys.clear();
      _pathStartTime = DateTime.now();
      _autoCenter = true; // Reset auto-center to true on start
    });

    final query = _scansRef.orderByChild('timestamp');

    _gpsSubscription = query.onChildAdded.listen((event) {
      if (!_isDrawingPath) return;

      if (event.snapshot.value != null && event.snapshot.key != null) {
        final key = event.snapshot.key!;
        if (_processedKeys.contains(key)) return;

        try {
          final scan = Map<String, dynamic>.from(event.snapshot.value as Map);
          final lat = _parseDouble(scan['lat']);
          final lng = _parseDouble(scan['lng']);
          final timestampStr = scan['timestamp'] as String?;

          // Filter out bad data (0,0 coordinates)
          if (lat != 0.0 && lng != 0.0 && timestampStr != null) {
            final gpsTimestamp = DateFormat("yyyy-MM-dd HH:mm:ss").parse(timestampStr);

            // Ensure data is newer than when we pressed "Start"
            if (_pathStartTime != null && gpsTimestamp.isAfter(_pathStartTime!)) {
              final newPoint = LatLng(lat, lng);

              // --- ACCURACY FIX: NOISE FILTER ---
              bool shouldAddPoint = false;

              if (_pathPoints.isEmpty) {
                shouldAddPoint = true; // Always add the very first point
              } else {
                // Calculate distance from the last accepted point
                final double dist = _distanceCalculator.as(LengthUnit.Meter, _pathPoints.last, newPoint);

                // Only add if moved more than threshold (e.g., 4 meters)
                if (dist >= _minMoveThresholdMeters) {
                  shouldAddPoint = true;
                }
              }

              if (shouldAddPoint) {
                setState(() {
                  _pathPoints.add(newPoint);
                  _processedKeys.add(key);

                  // Only move camera if Auto Center is enabled
                  if (_autoCenter) {
                    _mapController.move(newPoint, _mapController.camera.zoom);
                  }
                });
              }
            }
          }
        } catch (e) {
          debugPrint('Error parsing GPS data: $e');
        }
      }
    }, onError: (error) {
      _stopPathTracking();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('GPS Error: $error')),
      );
    });
  }

  Future<void> _stopPathTracking() async {
    _gpsSubscription?.cancel();
    setState(() {
      _isDrawingPath = false;
    });

    if (_pathPoints.isNotEmpty) {
      await _savePathToHistory(_pathPoints, _pathStartTime!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Path saved to History.')),
        );
      }
    }
  }

  Future<void> _savePathToHistory(List<LatLng> path, DateTime startTime) async {
    final List<Map<String, double>> geoPoints = path.map((latlng) => {
      'lat': latlng.latitude,
      'lng': latlng.longitude,
    }).toList();

    try {
      await _historyRef.push().set({
        'startTime': DateFormat("yyyy-MM-dd HH:mm:ss").format(startTime),
        'endTime': DateFormat("yyyy-MM-dd HH:mm:ss").format(DateTime.now()),
        'pointCount': geoPoints.length, // Useful for quick stats
        'path': geoPoints,
      });
    } catch (e) {
      debugPrint('History save error: $e');
    }
  }

  @override
  void dispose() {
    _gpsSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'GPS Path Tracker',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF123500),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
        ],
      ),
      drawer: DrawerScreen(),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: 16.0,
              // Stop map from rotating by gesture to keep North up (less confusing)
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              onPositionChanged: (position, hasGesture) {
                // If the user manually drags the map, turn off auto-center
                if (hasGesture && _autoCenter) {
                  setState(() {
                    _autoCenter = false;
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.car_controller.app',
              ),
              // The Path Line
              if (_pathPoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _pathPoints,
                      color: Colors.blueAccent,
                      strokeWidth: 5.0,
                      // isDotted: false,
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                  ],
                ),
              // Current Position Marker
              if (_pathPoints.isNotEmpty)
                MarkerLayer(
                  markers: [
                    Marker(
                      width: 40.0,
                      height: 40.0,
                      point: _pathPoints.last,
                      child: Container(
                        decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 6)
                            ]
                        ),
                        child: const Icon(
                          Icons.navigation, // Navigation arrow looks better than pin
                          color: Colors.blue,
                          size: 24.0,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // --- AUTO CENTER BUTTON ---
          // Shows up if user dragged away from the car
          if (!_autoCenter && _isDrawingPath)
            Positioned(
              right: 20,
              bottom: 100,
              child: FloatingActionButton.small(
                backgroundColor: Colors.white,
                child: const Icon(Icons.gps_fixed, color: Colors.blue),
                onPressed: () {
                  setState(() {
                    _autoCenter = true;
                    if (_pathPoints.isNotEmpty) {
                      _mapController.move(_pathPoints.last, _mapController.camera.zoom);
                    }
                  });
                },
              ),
            ),

          // --- CONTROLS ---
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isDrawingPath ? null : _startPathTracking,
                    icon: _isDrawingPath
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                    )
                        : const Icon(Icons.play_arrow, color: Colors.white),
                    label: Text(
                      _isDrawingPath ? 'Tracking...' : 'Start Path',
                      style: const TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isDrawingPath ? _stopPathTracking : null,
                    icon: const Icon(Icons.stop, color: Colors.white),
                    label: const Text(
                      'Stop Path',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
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