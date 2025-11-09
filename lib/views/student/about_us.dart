import 'package:flutter/material.dart';

const primaryPurple = Color(0xFF6A1B9A);

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(25, 105, 27, 154),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color.fromARGB(255, 105, 27, 154), Color.fromARGB(134, 105, 27, 154)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              child: Column(
                children: [
                  Image.asset(
                    width: double.infinity,
                    "assets/images/about-banner.png",
                    height: 200,
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "FusionFiesta",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Learn • Connect • Celebrate",
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: const [
                  _StatCard(number: "50+", label: "Events"),
                  _StatCard(number: "1000+", label: "Students"),
                  _StatCard(number: "20+", label: "Departments"),
                ],
              ),
            ),
            const SizedBox(height: 30),
            _buildGradientCard(
              title: "Who We Are",
              description:
                  "FusionFiesta is your one-stop event management platform for college students. "
                  "We bring together cultural, sports, and academic activities in one place, "
                  "so you never miss out on what’s happening around you!",
              icon: Icons.group,
              colors: [Color.fromARGB(57, 105, 27, 154), Color.fromARGB(11, 105, 27, 154)],
            ),
            const SizedBox(height: 20),
            _buildGradientCard(
              title: "Our Mission",
              description:
                  "To connect students with events, simplify registrations, "
                  "and make every college moment count.",
              icon: Icons.flag,
              colors: [Colors.deepPurple.shade100, Colors.deepPurple.shade50],
            ),
            const SizedBox(height: 20),
            _buildGradientCard(
              title: "Contact Us",
              description: "support@fusionfiesta.com\n+92 300 1234567",
              icon: Icons.contact_mail,
              colors: [Color.fromARGB(86, 105, 27, 154), Color.fromARGB(13, 105, 27, 154)],
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                "© 2025 FusionFiesta. All rights reserved.",
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradientCard({
    required String title,
    required String description,
    required IconData icon,
    required List<Color> colors,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Colors.white,
              child: Icon(icon, size: 28, color: Color(0xFF6A1B9A)),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 15, height: 1.4),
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

class _StatCard extends StatelessWidget {
  final String number;
  final String label;

  const _StatCard({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6A1B9A),
          ),
        ),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(color: Colors.black54)),
      ],
    );
  }
}
