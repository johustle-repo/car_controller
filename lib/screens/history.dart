import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // Make sure this matches the reference you save to in path_screen.dart
  final DatabaseReference _historyRef = FirebaseDatabase.instance.ref('path-history');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip History'),
        backgroundColor: const Color(0xFF123500),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder(
        stream: _historyRef.orderByChild('startTime').onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 60, color: Colors.grey),
                  SizedBox(height: 10),
                  Text("No recorded trips yet.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          // 1. Convert Firebase Map to List
          final dataMap = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final List<Map<String, dynamic>> historyList = [];

          dataMap.forEach((key, value) {
            final entry = Map<String, dynamic>.from(value as Map);
            entry['key'] = key; // Save the ID
            historyList.add(entry);
          });

          // 2. Sort by Date (Newest first)
          historyList.sort((a, b) {
            // Handle potential parsing errors safely
            try {
              final dateA = DateTime.parse(a['startTime']);
              final dateB = DateTime.parse(b['startTime']);
              return dateB.compareTo(dateA);
            } catch (e) {
              return 0;
            }
          });

          // 3. Build List
          return ListView.builder(
            itemCount: historyList.length,
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, index) {
              final trip = historyList[index];
              return _buildHistoryCard(context, trip);
            },
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, Map<String, dynamic> trip) {
    // --- CALCULATIONS ---
    DateTime start;
    DateTime end;
    try {
      start = DateTime.parse(trip['startTime']);
      end = DateTime.parse(trip['endTime']);
    } catch (e) {
      // Fallback if date is invalid
      start = DateTime.now();
      end = DateTime.now();
    }

    final duration = end.difference(start);

    // Parse path to calculate distance
    final List<dynamic> rawPath = trip['path'] ?? [];
    double totalDistanceMeters = 0;
    const distanceCalc = Distance();

    // Calculate total distance if we have more than 1 point
    if (rawPath.length > 1) {
      for (int i = 0; i < rawPath.length - 1; i++) {
        final p1 = LatLng(
            (rawPath[i]['lat'] as num).toDouble(),
            (rawPath[i]['lng'] as num).toDouble()
        );
        final p2 = LatLng(
            (rawPath[i+1]['lat'] as num).toDouble(),
            (rawPath[i+1]['lng'] as num).toDouble()
        );
        totalDistanceMeters += distanceCalc.as(LengthUnit.Meter, p1, p2);
      }
    }

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // Navigate to Detailed View
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TripDetailScreen(
                tripData: trip,
                totalDistance: totalDistanceMeters,
                duration: duration,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('MMM dd, yyyy • hh:mm a').format(start),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
              const Divider(),
              // Stats Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMiniStat(Icons.timer, _formatDuration(duration), "Duration"),
                  _buildMiniStat(Icons.route, _formatDistance(totalDistanceMeters), "Distance"),
                  _buildMiniStat(Icons.pin_drop, "${rawPath.length}", "Points"),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.green[700]),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ],
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return "${(meters / 1000).toStringAsFixed(2)} km";
    }
    return "${meters.toStringAsFixed(0)} m";
  }
}

// ---------------------------------------------------------
// NEW: DETAILED SCREEN SHOWING THE MAP OF THAT SPECIFIC TRIP
// ---------------------------------------------------------
class TripDetailScreen extends StatelessWidget {
  final Map<String, dynamic> tripData;
  final double totalDistance;
  final Duration duration;

  const TripDetailScreen({
    super.key,
    required this.tripData,
    required this.totalDistance,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final List<dynamic> rawPath = tripData['path'] ?? [];

    // Convert dynamic list to LatLng List
    final List<LatLng> pathPoints = rawPath.map((p) {
      return LatLng((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble());
    }).toList();

    // Calculate map bounds so it zooms to fit the whole path
    final bounds = LatLngBounds.fromPoints(pathPoints.isNotEmpty
        ? pathPoints
        : [const LatLng(0,0)]
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Details'),
        backgroundColor: const Color(0xFF123500),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // 1. SUMMARY HEADER
          Container(
            color: Colors.green.shade50,
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildBigStat("Time", _formatDuration(duration)),
                Container(width: 1, height: 40, color: Colors.grey.shade300),
                _buildBigStat("Distance", _formatDistance(totalDistance)),
                Container(width: 1, height: 40, color: Colors.grey.shade300),
                _buildBigStat("Points", "${pathPoints.length}"),
              ],
            ),
          ),

          // 2. THE MAP
          Expanded(
            child: pathPoints.isEmpty
                ? const Center(child: Text("No GPS data in this record."))
                : FlutterMap(
              options: MapOptions(
                // Auto-zoom to fit the path
                initialCameraFit: CameraFit.bounds(
                  bounds: bounds,
                  padding: const EdgeInsets.all(50),
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.car_controller.app',
                ),
                // Draw the Blue Line
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: pathPoints,
                      strokeWidth: 4.0,
                      color: Colors.blue,
                    ),
                  ],
                ),
                // Draw Start and End Markers
                MarkerLayer(
                  markers: [
                    // Start Flag (Green)
                    if (pathPoints.isNotEmpty)
                      Marker(
                        point: pathPoints.first,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.flag, color: Colors.green, size: 30),
                      ),
                    // End Pin (Red)
                    if (pathPoints.isNotEmpty)
                      Marker(
                        point: pathPoints.last,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.location_on, color: Colors.red, size: 30),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Helpers for the Detail Screen ---

  Widget _buildBigStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF123500))),
      ],
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    if (d.inHours > 0) {
      return "${d.inHours}h ${d.inMinutes.remainder(60)}m";
    }
    return "${d.inMinutes}m ${d.inSeconds.remainder(60)}s";
  }

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return "${(meters / 1000).toStringAsFixed(2)} km";
    }
    return "${meters.toStringAsFixed(0)} m";
  }
}