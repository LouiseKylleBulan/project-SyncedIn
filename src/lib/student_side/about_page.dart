import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF2E7D32);
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'About SyncedIn',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildMissionSection(textTheme),
            const SizedBox(height: 30),
            _buildTeamSection(textTheme),
          ],
        ),
      ),
    );
  }

  Widget _buildMissionSection(TextTheme textTheme) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Our Mission",
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Turning Screen Time into Learning Time",
              style: textTheme.titleMedium?.copyWith(
                fontStyle: FontStyle.italic,
                color: Colors.black54,
              ),
            ),
            const Divider(height: 24, thickness: 1),
            Text(
              "In a country where 97.5 million people are online and students spend nearly 9 hours a day on their screens, we noticed a massive problem: digital noise. Students are constantly battling distractions, struggling with inefficient study habits, and feeling isolated in their academic journey.",
              style: textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 16),
            Text(
              "At SyncedIn, we believe technology shouldn't be the distraction—it should be the solution. Our mission is to bridge the gap between digital habits and academic success, empowering Filipino students to transform their idle screen time into productive, engaging learning experiences.",
              style: textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamSection(TextTheme textTheme) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Meet Team Syncers",
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "We are a group of BS Information Technology students from West Visayas State University who understand the student struggle because we live it every day.",
              style: textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
            const Divider(height: 24, thickness: 1),
            _buildTeamMember(
              name: "Louise Kylle Bulan",
              role: "Chief Executive Officer (CEO)",
              icon: Icons.person_outline,
            ),
            _buildTeamMember(
              name: "Kent Jasper Abella",
              role: "Chief Technology Officer (CTO)",
              icon: Icons.code,
            ),
            _buildTeamMember(
              name: "Rhazel May Despi",
              role: "Chief Product Officer (CPO)",
              icon: Icons.lightbulb_outline,
            ),
            _buildTeamMember(
              name: "Rhesty John Fernandez",
              role: "Lead Developer",
              icon: Icons.build_circle_outlined,
            ),
            _buildTeamMember(
              name: "Jemmart Gumban",
              role: "Chief Financial Officer (CFO)",
              icon: Icons.account_balance_wallet_outlined,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamMember({
    required String name,
    required String role,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.green.shade700, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  role,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
