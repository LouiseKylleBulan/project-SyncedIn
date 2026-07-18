// lib/services/backgrounds.dart
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

//source https://free-game-assets.itch.io/free-summer-pixel-art-backgrounds

/// Hardcoded land & sky files
final List<Map<String, dynamic>> lands = [
  {'name': "land1", 'price': 50},
  {'name': "land2", 'price': 50},
  {'name': "land3", 'price': 75},
  {'name': "land4", 'price': 75},
  {'name': "land5", 'price': 100},
  {'name': "land6", 'price': 100},
  {'name': "land7", 'price': 125},
  {'name': "land8", 'price': 125},
  {'name': "land9", 'price': 150},
  {'name': "land10", 'price': 150},
  {'name': "land11", 'price': 200},
  {'name': "land12", 'price': 200},
];

final List<Map<String, dynamic>> skies = [
  {'name': "sky1", 'price': 50},
  {'name': "sky2", 'price': 50},
  {'name': "sky3", 'price': 75},
  {'name': "sky4", 'price': 75},
  {'name': "sky5", 'price': 150}, 
  {'name': "sky6", 'price': 150},
  {'name': "sky7", 'price': 200},
  {'name': "sky8", 'price': 200},
];

// The old `darkSkies` list is no longer needed and has been removed.

/// Load layered background (sky + land + optional time-of-day overlay)
Future<Component> loadLayeredBackground(
  FlameGame game, {
  required String land,
  required String sky,
}) async {
  final skyFile = "assets/images/background/$sky.png";
  final landFile = "assets/images/background/$land.png";

  final skyImg = await game.images.load(skyFile);
  final landImg = await game.images.load(landFile);

  final size = game.size;

  // Sky layer
  final skyComponent =
      SpriteComponent.fromImage(skyImg)
        ..size = size
        ..anchor = Anchor.center
        ..position = size / 2;

  // Land layer
  final landComponent =
      SpriteComponent.fromImage(landImg)
        ..size = size
        ..anchor = Anchor.center
        ..position = size / 2;

  // Group layers
  final bgGroup = PositionComponent();
  bgGroup.add(skyComponent);
  bgGroup.add(landComponent);

  // ✅ --- START: NEW TIME-BASED OVERLAY LOGIC ---

  // 1. Get the current time and hour (0-23)
  final now = DateTime.now();
  final currentHour = now.hour;

  // 2. Check the time and add the correct overlay
  Paint? overlayPaint;

  // Afternoon (12 PM to 5:59 PM) -> Orange filter
  if (currentHour >= 12 && currentHour < 18) {
    overlayPaint = Paint()..color = Colors.orange.withOpacity(0.2);
  }
  // Night (8 PM to 5:59 AM) -> Dark filter
  else if (currentHour >= 20 || currentHour < 6) {
    overlayPaint =
        Paint()..color = const Color.fromARGB(255, 54, 53, 53).withOpacity(0.4);
  }

  // 3. If an overlay paint was created, add the component
  if (overlayPaint != null) {
    final overlay =
        RectangleComponent(size: size, paint: overlayPaint)
          ..anchor = Anchor.center
          ..position = size / 2;
    bgGroup.add(overlay);
  }

  // ✅ --- END: NEW LOGIC ---

  return bgGroup;
}
