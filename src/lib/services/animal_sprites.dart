// lib/services/animal_sprites.dart
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'backgrounds.dart';

final List<Map<String, dynamic>> animals = [
  {'name': 'cat', 'price': 100},
  {'name': 'frog', 'price': 150},
  {'name': 'crab', 'price': 200},
  {'name': 'chicken', 'price': 120},
  {'name': 'turtle', 'price': 250},
  {'name': 'skunk', 'price': 180},
];

String getAnimalSpritePath(String name) {
  switch (name.toLowerCase()) {
    case "cat":
      return "assets/images/sprites/cat.png";
    //source https://toffeecraft.itch.io/cat-pack
    case "frog":
      return "assets/images/sprites/frog.png";
    case "crab":
      return "assets/images/sprites/crab.png";
    case "chicken":
      return "assets/images/sprites/chicken.png";
    case "turtle":
      return "assets/images/sprites/turtle.png";
    case "skunk":
      return "assets/images/sprites/skunk.png";
    default:
      return "assets/images/sprites/cat.png";
  }
}

SpriteAnimationData getAnimalSpriteAnimationData(String name) {
  switch (name.toLowerCase()) {
    case "cat":
      return SpriteAnimationData.sequenced(
        amount: 10,
        stepTime: 0.2,
        textureSize: Vector2(32, 32),
      );
    default:
      return SpriteAnimationData.sequenced(
        amount: 4,
        stepTime: 0.2,
        textureSize: Vector2(16, 16),
      );
  }
}

class AnimalSpriteGame extends FlameGame {
  final String animalName;
  final String skyName;
  final String landName;
  // ✅ FIX 1: Add a new optional parameter for the position offset
  final Vector2? spritePositionOffset;

  SpriteAnimationComponent? spriteAnimation;
  Component? backgroundGroup;

  // ✅ FIX 2: Update the constructor to accept the new named parameter
  AnimalSpriteGame(
    this.animalName,
    this.skyName,
    this.landName, {
    this.spritePositionOffset,
  });

  @override
  Future<void> onLoad() async {
    images.prefix = '';
    await super.onLoad();

    backgroundGroup = await loadLayeredBackground(
      this,
      land: landName,
      sky: skyName,
    );
    add(backgroundGroup!);

    final spriteSheet = await images.load(getAnimalSpritePath(animalName));
    final spriteData = getAnimalSpriteAnimationData(animalName);

    spriteAnimation = SpriteAnimationComponent.fromFrameData(
      spriteSheet,
      spriteData,
    )..anchor = Anchor.center;

    add(spriteAnimation!);
    _resizeAndRecenter();
  }

  @override
  void onGameResize(Vector2 canvasSize) {
    super.onGameResize(canvasSize);
    _resizeAndRecenter();
  }

  void _resizeAndRecenter() {
    if (spriteAnimation != null) {
      final minSide = size.x < size.y ? size.x : size.y;

      // ✅ FIX 3: Use the provided offset, or fall back to the default
      final defaultOffset = Vector2(0, 20); // The original hardcoded offset
      final centerPosition = Vector2(size.x / 2, size.y / 2);

      spriteAnimation!
        ..size = Vector2.all(minSide * 0.5)
        ..position = centerPosition + (spritePositionOffset ?? defaultOffset);
    }

    if (backgroundGroup != null && backgroundGroup is PositionComponent) {
      for (final component in (backgroundGroup as PositionComponent).children) {
        if (component is PositionComponent) {
          component.size = size;
          component.position = size / 2;
        }
      }
    }
  }

  @override
  Color backgroundColor() => Colors.white;
}
