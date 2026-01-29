import 'package:flutter/material.dart';

class UserGuidelinesPage extends StatelessWidget {
  const UserGuidelinesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ecomow User Manual'),
        backgroundColor: const Color(0xFF123500),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Header
          const Text(
            'Model Series: Eco-Smart X1',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 10),

          // 1. Safety Section (High Priority)
          _buildSectionCard(
            title: '1. Safety First ⚠️',
            color: Colors.red.shade50,
            icon: Icons.warning_amber_rounded,
            iconColor: Colors.red,
            children: [
              _buildBullet('Keep children and pets inside during operation.'),
              _buildBullet('Locate the RED STOP BUTTON on top for emergencies.'),
              _buildBullet('Never lift the mower while blades are spinning.'),
              _buildBullet('Do not operate during heavy flooding.'),
            ],
          ),

          // 2. Installation
          _buildSectionCard(
            title: '2. Setup & Installation',
            icon: Icons.settings_input_component,
            children: [
              _buildBullet('Place Charging Station on flat ground in the shade.'),
              _buildBullet('Ensure 1 meter (3ft) clearance in front of station.'),
              _buildBullet('Secure boundary wire pegs every 75cm.'),
              _buildBullet('Avoid sharp 90° angles; curve wires at corners.'),
            ],
          ),

          // 3. Operations
          _buildSectionCard(
            title: '3. Controls',
            icon: Icons.gamepad,
            children: [
              _buildBullet('POWER: Hold for 3 seconds to turn ON.'),
              _buildBullet('HOME: Commands mower to dock.'),
              _buildBullet('START: Resumes mowing cycle.'),
              _buildBullet('Rec: Set height to Level 4/5 for first cut.'),
            ],
          ),

          // 4. Maintenance
          _buildSectionCard(
            title: '4. Maintenance',
            icon: Icons.build,
            children: [
              _buildBullet('Weekly: Brush grass off chassis (No hoses!).'),
              _buildBullet('Monthly: Inspect blades for dullness.'),
              _buildBullet('Winter: Fully charge battery and store indoors.'),
            ],
          ),

          const SizedBox(height: 20),
          Center(
            child: ElevatedButton.icon(
              onPressed: () {
                // Logic to contact support could go here
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Connecting to Support...')),
                );
              },
              icon: const Icon(Icons.support_agent),
              label: const Text('Contact Support'),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Helper Widget to build the distinct sections
  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
    required IconData icon,
    Color color = const Color(0xFFF5F5F5), // Default light grey
    Color iconColor = Colors.green,
  }) {
    return Card(
      color: color,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }

  // Helper Widget for Bullet points
  Widget _buildBullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}