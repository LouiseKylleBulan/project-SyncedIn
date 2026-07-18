import 'package:flutter/material.dart';
import 'dart:math';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const BadgeList(),
    );
  }
}

class BadgeList extends StatefulWidget {
  const BadgeList({super.key});

  @override
  State<BadgeList> createState() => _BadgeListState();
}

class _BadgeListState extends State<BadgeList> {
  final List<IconData> randomIcons = [
    Icons.local_fire_department,
    Icons.timer,
    Icons.shopping_cart,
    Icons.style,
    Icons.brush,
    Icons.self_improvement,
    Icons.star,
    Icons.book,
    Icons.access_time_filled,
    Icons.sports_esports,
  ];

  final List<Map<String, dynamic>> badges = [
    {"name": "3-Days Streak", "desc": "You maintained a 3-day streak!", "locked": false},
    {"name": "9-Days Streak", "desc": "9 consecutive days of study!", "locked": false},
    {"name": "20-Days Streak", "desc": "20 days without breaking your streak!", "locked": false},
    {"name": "30-Min Grind", "desc": "You studied for 30 minutes!", "locked": false},
    {"name": "1-Hour Grind", "desc": "You studied for 1 hour!", "locked": false},
    {"name": "First Purchase", "desc": "Your first in-game store purchase!", "locked": false},
    {"name": "Fashionista", "desc": "You customized your avatar!", "locked": false},
    {"name": "Aesthetic", "desc": "Unlocked a new theme!", "locked": false},
    {"name": "Keep It Calm", "desc": "Used focus mode for 1 hour!", "locked": false},

    // Random locked achievements
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
    {"name": "???", "desc": "Unlock this badge to see the details.", "locked": true},
  ];

  String? selectedBadge;
  String? selectedDescription;

  void showBadgeDescription(String badge, String description) {
    setState(() {
      selectedBadge = badge;
      selectedDescription = description;
    });
  }

  void closePopup() {
    setState(() {
      selectedBadge = null;
      selectedDescription = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Badges',
          style: TextStyle(color: Colors.green),
        ),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.green),
          onPressed: () {},
        ),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: badges.length,
              itemBuilder: (context, index) {
                bool isLocked = badges[index]["locked"];
                String badgeName = badges[index]["name"];
                String badgeDesc = badges[index]["desc"];

                return GestureDetector(
                  onTap: isLocked ? null : () => showBadgeDescription(badgeName, badgeDesc),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.green,
                        child: Icon(
                          isLocked ? Icons.lock : randomIcons[Random().nextInt(randomIcons.length)],
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(badgeName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                );
              },
            ),
          ),

          // Pop-up overlay when a badge is clicked
          if (selectedBadge != null)
            GestureDetector(
              onTap: closePopup,
              child: Container(
                color: Colors.black.withOpacity(0.5),
                alignment: Alignment.center,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: 300,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          selectedBadge!,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        Text(selectedDescription!, textAlign: TextAlign.center),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: closePopup,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text("Close"),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}