import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gemini_demo/student_side/achievements_page.dart';
import 'package:provider/provider.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/user_model.dart';
import '../providers/user_provider.dart';
import '../services/animal_sprites.dart';
import '../services/badge_service.dart';
import '../models/badge_model.dart' as app_badge;
import 'settings.dart' as app_settings;

Color _colorFromHex(String hexColor) {
  final hexCode = hexColor.replaceAll('#', '');
  return Color(int.parse('FF$hexCode', radix: 16));
}

extension ColorToHex on Color {
  String toHex() => '#${value.toRadixString(16).substring(2, 8).toUpperCase()}';
}

class AnimalThumbnailGame extends FlameGame {
  final String animalName;
  AnimalThumbnailGame(this.animalName);
  @override
  Color backgroundColor() => Colors.transparent;
  @override
  Future<void> onLoad() async {
    images.prefix = '';
    super.onLoad();
    try {
      final fullPath = getAnimalSpritePath(animalName);
      final spriteData = getAnimalSpriteAnimationData(animalName);
      final spriteSheet = await Flame.images.load(fullPath);
      final animation = SpriteAnimation.fromFrameData(spriteSheet, spriteData);
      final spriteComponent = SpriteAnimationComponent(
        animation: animation,
        size: Vector2.all(80),
        anchor: Anchor.center,
      );
      spriteComponent.position = size / 2;
      add(spriteComponent);
    } catch (e) {}
  }
}

class AnimalAvatarGame extends FlameGame {
  final String animalName;
  AnimalAvatarGame(this.animalName);
  @override
  Color backgroundColor() => Colors.transparent;
  @override
  Future<void> onLoad() async {
    images.prefix = '';
    super.onLoad();
    try {
      final fullPath = getAnimalSpritePath(animalName);
      final spriteData = getAnimalSpriteAnimationData(animalName);
      final spriteSheet = await Flame.images.load(fullPath);
      final animation = SpriteAnimation.fromFrameData(spriteSheet, spriteData);
      final spriteComponent = SpriteAnimationComponent(
        animation: animation,
        size: Vector2.all(120),
        anchor: Anchor.center,
      );
      spriteComponent.position = size / 2;
      add(spriteComponent);
    } catch (e) {}
  }
}

class UserProfilePage extends StatefulWidget {
  final String? userId;

  const UserProfilePage({super.key, this.userId});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  late TabController _tabController;
  late UniqueKey _gamePreviewKey;
  bool _isCurrentUser = false;
  bool _welcomeBadgeChecked = false;

  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _gamePreviewKey = UniqueKey();
  }

  @override
  void dispose() {
    _bioController.dispose();
    _nameController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _checkAndAwardWelcomeBadge(BuildContext context) {
    if (_welcomeBadgeChecked || !mounted) return;

    if (!_isCurrentUser) return;

    final userProvider = context.read<UserProvider>();
    if (!userProvider.isLoading && userProvider.user != null) {
      if (userProvider.user!.earnedBadges.isEmpty) {
        _welcomeBadgeChecked = true;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            BadgeService().awardBadge(context, app_badge.BadgeType.welcome);
          }
        });
      } else {
        _welcomeBadgeChecked = true;
      }
    }
  }

  void _showColorPickerDialog(UserProvider userProvider) {
    Color pickerColor = _colorFromHex(userProvider.user!.avatarBackgroundColor);

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Pick a Frame Color'),
            content: SingleChildScrollView(
              child: ColorPicker(
                pickerColor: pickerColor,
                onColorChanged: (color) => pickerColor = color,
                pickerAreaHeightPercent: 0.8,
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text('Cancel', style: TextStyle(color: _primaryGreen)),
                onPressed: () => Navigator.of(context).pop(),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Select'),
                onPressed: () {
                  userProvider.equipItem('color', pickerColor.toHex());
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
    );
  }

  Future<void> _showEditBioDialog(
    BuildContext context,
    UserProvider userProvider,
  ) async {
    _bioController.text = userProvider.user?.bio ?? '';
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Edit Your Bio'),
          content: TextField(
            controller: _bioController,
            maxLines: 4,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Tell everyone a little about yourself...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _primaryGreen, width: 2),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Cancel', style: TextStyle(color: _primaryGreen)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Save'),
              onPressed: () async {
                await userProvider.updateBio(_bioController.text.trim());
                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Bio updated!'),
                      backgroundColor: _primaryGreen,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showEditNameDialog(
    BuildContext context,
    UserProvider userProvider,
  ) async {
    _nameController.text = userProvider.user?.name ?? '';
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Edit Your Name'),
          content: TextField(
            controller: _nameController,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Enter your new name',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _primaryGreen, width: 2),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Cancel', style: TextStyle(color: _primaryGreen)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Save'),
              onPressed: () async {
                final newName = _nameController.text.trim();
                if (newName.isNotEmpty) {
                  await userProvider.updateUsername(newName);
                  if (mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Name updated!'),
                        backgroundColor: _primaryGreen,
                      ),
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final currentUserId = userProvider.user?.uid;

    _isCurrentUser = widget.userId == null || widget.userId == currentUserId;

    if (_isCurrentUser) {
      _checkAndAwardWelcomeBadge(context);
    }

    if (!_isCurrentUser) {
      return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future:
            FirebaseFirestore.instance
                .collection('users')
                .doc(widget.userId)
                .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              backgroundColor: _lightBackground,
              appBar: AppBar(backgroundColor: _primaryGreen),
              body: const Center(child: CircularProgressIndicator()),
            );
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Scaffold(
              backgroundColor: _lightBackground,
              appBar: AppBar(
                title: const Text("Error"),
                backgroundColor: _primaryGreen,
              ),
              body: const Center(child: Text('User not found.')),
            );
          }
          final user = UserModel.fromFirestore(snapshot.data!);
          return _buildPageContent(context, userProvider, user);
        },
      );
    }

    if (userProvider.isLoading) {
      return Scaffold(
        backgroundColor: _lightBackground,
        appBar: AppBar(backgroundColor: _primaryGreen),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (userProvider.user == null) {
      return Scaffold(
        backgroundColor: _lightBackground,
        appBar: AppBar(
          title: const Text("Error"),
          backgroundColor: _primaryGreen,
        ),
        body: const Center(child: Text('User not found.')),
      );
    }
    return _buildPageContent(context, userProvider, userProvider.user!);
  }

  Widget _buildPageContent(
    BuildContext context,
    UserProvider userProvider,
    UserModel user,
  ) {
    const double bannerHeight = 180;
    const double bannerTopMargin = 10;
    const double avatarRadius = 60;
    const double avatarTopPos = bannerTopMargin + bannerHeight - avatarRadius;

    return Scaffold(
      backgroundColor: _lightBackground,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: _primaryGreen,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              _isCurrentUser ? 'My Profile' : "${user.name}'s Profile",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              if (_isCurrentUser)
                IconButton(
                  icon: const Icon(Icons.settings_rounded, color: Colors.white),
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const app_settings.Settings(),
                      ),
                    );
                  },
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_primaryGreen, _accentTeal],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(40),
                    ),
                  ),
                ),
                Column(
                  children: [
                    Container(
                      height: bannerHeight,
                      margin: const EdgeInsets.fromLTRB(
                        20,
                        bannerTopMargin,
                        20,
                        0,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/images/background/${user.equippedSky.toLowerCase()}.png',
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Image.asset(
                                'assets/images/background/${user.equippedLand.toLowerCase()}.png',
                                fit: BoxFit.fitWidth,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 70),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          _buildUserInfo(user, userProvider),
                          const SizedBox(height: 24),
                          _buildCombinedInfoSection(
                            context,
                            userProvider,
                            user,
                          ),
                          const SizedBox(height: 20),
                          _buildInventorySection(userProvider, user),
                          const SizedBox(height: 20),
                          _buildAchievementsSection(user),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  top: avatarTopPos,
                  child: GestureDetector(
                    onTap:
                        _isCurrentUser
                            ? () => _showColorPickerDialog(userProvider)
                            : null,
                    child: Stack(
                      children: [
                        Container(
                          height: avatarRadius * 2,
                          width: avatarRadius * 2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _colorFromHex(user.avatarBackgroundColor),
                            border: Border.all(color: Colors.white, width: 5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.25),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: GameWidget(
                              key: _gamePreviewKey,
                              game: AnimalAvatarGame(user.equippedAnimal),
                            ),
                          ),
                        ),
                        if (_isCurrentUser)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _primaryGreen,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.palette_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                      ],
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

  Widget _buildUserInfo(UserModel user, UserProvider userProvider) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                user.name,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (_isCurrentUser)
              IconButton(
                icon: Icon(
                  Icons.edit_rounded,
                  size: 20,
                  color: Colors.grey[500],
                ),
                onPressed: () {
                  _showEditNameDialog(context, userProvider);
                },
                constraints: const BoxConstraints(),
                splashRadius: 20,
                padding: const EdgeInsets.only(left: 8),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            user.email ?? '',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        // --- ADDED: Discreet Login Streak Display ---
        if (user.currentStreak > 0) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.orange.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 16,
                  color: Colors.orange[700],
                ),
                const SizedBox(width: 4),
                Text(
                  "${user.currentStreak} Day Login Streak",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[800],
                  ),
                ),
              ],
            ),
          ),
        ],
        // ------------------------------------------
      ],
    );
  }

  Widget _buildCombinedInfoSection(
    BuildContext context,
    UserProvider userProvider,
    UserModel user,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "About Me",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (_isCurrentUser)
                IconButton(
                  icon: Icon(Icons.edit_rounded, color: _primaryGreen),
                  onPressed: () => _showEditBioDialog(context, userProvider),
                  tooltip: "Edit Bio",
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  splashRadius: 20,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            user.bio.isNotEmpty && user.bio != 'No bio yet!'
                ? user.bio
                : 'No bio added yet.',
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Divider(color: Colors.grey.withOpacity(0.1), thickness: 1.5),
          const SizedBox(height: 16),
          _buildInfoRow(
            Icons.school_rounded,
            "Institution",
            user.school ?? "Not set",
          ),
          const SizedBox(height: 20),
          _buildInfoRow(
            Icons.bar_chart_rounded,
            "Year Level",
            user.yearLevel ?? "Not set",
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _primaryGreen.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: _primaryGreen, size: 22),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInventorySection(UserProvider userProvider, UserModel user) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Text(
              _isCurrentUser ? 'My Collection' : 'Collection',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: false,
                dividerHeight: 0,
                labelColor: _primaryGreen,
                unselectedLabelColor: Colors.grey[500],
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                indicatorPadding: const EdgeInsets.all(4),
                indicatorSize: TabBarIndicatorSize.tab,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'Animals'),
                  Tab(text: 'Lands'),
                  Tab(text: 'Skies'),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 240,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildItemGrid(
                  userProvider,
                  'animal',
                  user.unlockedAnimals,
                  user.equippedAnimal,
                ),
                _buildItemGrid(
                  userProvider,
                  'land',
                  user.unlockedLands,
                  user.equippedLand,
                ),
                _buildItemGrid(
                  userProvider,
                  'sky',
                  user.unlockedSkies,
                  user.equippedSky,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementsSection(UserModel user) {
    final earnedBadgeIds = user.earnedBadges;
    final allBadges = app_badge.BadgeRegistry.getAllBadges();
    final unlockedBadges =
        allBadges.where((b) => earnedBadgeIds.contains(b.idString)).toList();
    final previewBadges = unlockedBadges.take(4).toList();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Badges',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (unlockedBadges.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.amber.shade100),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.emoji_events_rounded,
                        size: 14,
                        color: Colors.amber.shade800,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "${unlockedBadges.length} Unlocked",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.amber.shade800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (previewBadges.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.emoji_events_outlined,
                        size: 32,
                        color: Colors.grey[400],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "No badges unlocked yet",
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: previewBadges.length,
              itemBuilder: (context, index) {
                final badge = previewBadges[index];
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            badge.color.withOpacity(0.1),
                            badge.color.withOpacity(0.2),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: badge.color.withOpacity(0.2)),
                      ),
                      child: Icon(badge.icon, color: badge.color, size: 24),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Text(
                        badge.name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[800],
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              },
            ),
          if (previewBadges.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AchievementsPage(),
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: _primaryGreen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  backgroundColor: _primaryGreen.withOpacity(0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.grid_view_rounded, size: 16),
                label: const Text(
                  "View All Badges",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemGrid(
    UserProvider userProvider,
    String itemType,
    List<String> unlockedItems,
    String equippedItem,
  ) {
    if (unlockedItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.widgets_outlined, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              "No items collected yet",
              style: TextStyle(color: Colors.grey[500], fontSize: 15),
            ),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: unlockedItems.length,
      itemBuilder: (context, index) {
        final item = unlockedItems[index];
        final bool isEquipped = (item == equippedItem);
        final assetPath = 'assets/images/background/${item.toLowerCase()}.png';

        return InkWell(
          onTap:
              _isCurrentUser && !isEquipped
                  ? () async {
                    await userProvider.equipItem(itemType, item);
                    if (mounted) {
                      setState(() {
                        _gamePreviewKey = UniqueKey();
                      });
                    }
                  }
                  : null,
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  border:
                      isEquipped
                          ? Border.all(color: _primaryGreen, width: 3)
                          : Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.grey.shade50,
                  boxShadow:
                      isEquipped
                          ? [
                            BoxShadow(
                              color: _primaryGreen.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                          : [],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child:
                      itemType == 'animal'
                          ? GameWidget(game: AnimalThumbnailGame(item))
                          : Image.asset(assetPath, fit: BoxFit.cover),
                ),
              ),
              if (isEquipped)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _primaryGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
