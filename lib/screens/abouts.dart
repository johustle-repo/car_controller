import 'package:flutter/material.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  // --- DATA CONFIGURATION ---
  static const Color brandColor = Color(0xFF123500);
  static const String appVersion = "v2.1.0";
  static const String contactEmail = "support@ecomow.com";
  static const String address = "123 Green Way, Eco City, PH";

  // List of Developers
  static const List<String> developers = [
    "Mark Jhon Paul Villacorta",
    "Kimberly Aspa",
    "Jenelyn Fernandez",
    "Jonalyn Ignacio",
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Who We Are'),
        backgroundColor: brandColor,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. HEADER SECTION
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(bottom: 30),
              decoration: const BoxDecoration(
                color: brandColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Icon(Icons.grass, size: 80, color: Colors.white),
                  const SizedBox(height: 10),
                  const Text(
                    'Ecomow',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                  Text(
                    'Smart Mowing. Silent Future.',
                    style: TextStyle(color: Colors.white.withOpacity(0.8)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 2. STATISTICS ROW
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStatCard('50k+', 'Lawns\nMowed'),
                  _buildStatCard('120', 'Countries\nServed'),
                  _buildStatCard('100%', 'Carbon\nNeutral'),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 3. CONTENT BODY
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- OUR STORY ---
                  const Text(
                    'Our Story',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: brandColor),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Founded in 2024, Ecomow started with a simple idea: Lawn care shouldn\'t wake up the neighbors or hurt the planet. We combine advanced robotics with eco-friendly battery tech to keep your grass green and your conscience clean.',
                    style: TextStyle(fontSize: 15, height: 1.5, color: Colors.black87),
                  ),

                  const SizedBox(height: 25),

                  // --- MEET THE DEVELOPERS (NEW SECTION) ---
                  const Text(
                    'Meet the Developers',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: brandColor),
                  ),
                  const SizedBox(height: 10),

                  // This loop creates a card for every name in the list
                  ...developers.map((name) => _buildDeveloperCard(name)),

                  const SizedBox(height: 25),

                  // --- CONTACT INFO ---
                  const Text(
                    'Contact Information',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: brandColor),
                  ),
                  const SizedBox(height: 10),
                  _buildContactRow(Icons.email, contactEmail),
                  _buildContactRow(Icons.map, address),
                  _buildContactRow(Icons.info_outline, 'Version: $appVersion'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  // 1. Stats Card
  Widget _buildStatCard(String value, String label) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: brandColor),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  // 2. Developer Card (NEW)
  Widget _buildDeveloperCard(String name) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: brandColor.withOpacity(0.1),
          child: Text(
            name[0], // First letter of the name
            style: const TextStyle(
                color: brandColor, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Developer Team'),
      ),
    );
  }

  // 3. Contact Row
  Widget _buildContactRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: brandColor, size: 20),
          const SizedBox(width: 15),
          Text(text, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}