import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../services/animal_sprites.dart';
import 'package:flame/components.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const CharacterScreen(),
    );
  }
}

class CharacterScreen extends StatelessWidget {
  const CharacterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const selectedAnimal = "xmascat";
    const selectedSky = "sky3";
    const selectedLand = "land7";
    const int dayCounter = 20;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.green),
          onPressed: () => Navigator.pushNamed(context, 'homepage'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // ... (Streak Tracker and Counter Rows are the same)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children:
                  ["S", "M", "T", "W", "T", "F", "S"]
                      .map(
                        (day) => Column(
                          children: [
                            Text(
                              day,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Icon(Icons.check_circle, color: Colors.green),
                          ],
                        ),
                      )
                      .toList(),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "$dayCounter Days Streak!",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.store, color: Colors.green),
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 10),

            Text(
              'Day $dayCounter',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),

            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green),
                borderRadius: BorderRadius.circular(10),
              ),
              child: GameWidget(
                // ✅ PASS THE CUSTOM POSITION OFFSET HERE
                game: AnimalSpriteGame(
                  selectedAnimal,
                  selectedSky,
                  selectedLand,
                  // Adjust these X and Y values to change the position
                  // Y > 0 moves it DOWN, Y < 0 moves it UP
                  // X > 0 moves it RIGHT, X < 0 moves it LEFT
                  spritePositionOffset: Vector2(0, 55),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // ... (Wardrobe & Theme Buttons are the same)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Colors.green),
                  ),
                  child: const Text(
                    "Wardrobe",
                    style: TextStyle(color: Colors.green),
                  ),
                ),
                const SizedBox(width: 15),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Colors.green),
                  ),
                  child: const Text(
                    "Theme",
                    style: TextStyle(color: Colors.green),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
