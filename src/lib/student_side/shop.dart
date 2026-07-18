import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flame/sprite.dart';
import 'package:flame/widgets.dart';
import '../models/user_model.dart';
import '../providers/user_provider.dart';
import '../services/animal_sprites.dart';
import '../services/backgrounds.dart';

Color _colorFromHex(String hexColor) {
  final hexCode = hexColor.replaceAll('#', '');
  return Color(int.parse('FF$hexCode', radix: 16));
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
    final fullPath = getAnimalSpritePath(animalName);
    final spriteData = getAnimalSpriteAnimationData(animalName);
    final spriteSheet = await images.load(fullPath);
    final animation = SpriteAnimation.fromFrameData(spriteSheet, spriteData);
    final spriteComponent = SpriteAnimationComponent(
      animation: animation,
      size: Vector2.all(90),
      anchor: Anchor.center,
    );
    spriteComponent.position = size / 2;
    add(spriteComponent);
  }
}

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  late List<Map<String, dynamic>> shopAnimals;
  late List<Map<String, dynamic>> shopLands;
  late List<Map<String, dynamic>> shopSkies;

  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  void _initializeShopItems(UserProvider userProvider) {
    if (userProvider.user == null) {
      shopAnimals = [];
      shopLands = [];
      shopSkies = [];
      return;
    }

    final user = userProvider.user!;
    shopAnimals =
        animals
            .map(
              (item) => _createShopItem(
                item,
                user.unlockedAnimals,
                user.equippedAnimal,
              ),
            )
            .toList();
    shopLands =
        lands
            .map(
              (item) =>
                  _createShopItem(item, user.unlockedLands, user.equippedLand),
            )
            .toList();
    shopSkies =
        skies
            .map(
              (item) =>
                  _createShopItem(item, user.unlockedSkies, user.equippedSky),
            )
            .toList();
  }

  Map<String, dynamic> _createShopItem(
    Map<String, dynamic> itemData,
    List<String> unlockedItems,
    String equippedItemName,
  ) {
    final String name = itemData['name'];
    return {
      'name': name,
      'price': itemData['price'],
      'isBought': unlockedItems.contains(name),
      'isEquipped': name == equippedItemName,
    };
  }

  void _handleEquip(BuildContext context, String category, String itemName) {
    final userProvider = context.read<UserProvider>();
    userProvider.equipItem(category, itemName);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${itemName[0].toUpperCase()}${itemName.substring(1)} equipped!',
        ),
        backgroundColor: _primaryGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleBuy(
    BuildContext context,
    String category,
    String itemName,
    int price,
  ) async {
    final userProvider = context.read<UserProvider>();

    final didConfirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Confirm Purchase'),
            content: Text(
              'Are you sure you want to buy "$itemName" for $price points?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('Cancel', style: TextStyle(color: _primaryGreen)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Buy'),
              ),
            ],
          ),
    );

    if (didConfirm == true && mounted) {
      final success = await userProvider.buyItem(category, itemName, price);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully purchased $itemName!'),
            backgroundColor: _primaryGreen,
          ),
        );
      } else if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchase failed. Not enough points!'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    _initializeShopItems(userProvider);

    if (userProvider.isLoading) {
      return Scaffold(
        backgroundColor: _lightBackground,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (userProvider.user == null) {
      return Scaffold(
        backgroundColor: _lightBackground,
        appBar: AppBar(title: const Text('Shop')),
        body: const Center(child: Text('Please log in to access the shop.')),
      );
    }

    final user = userProvider.user!;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _lightBackground,
        body: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          _buildLivePreview(user),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Divider(
                              height: 1,
                              color: Colors.grey.withOpacity(0.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ];
                },
                body: TabBarView(
                  children: [
                    _buildShopGrid(shopAnimals, 'animal'),
                    _buildShopGrid(shopLands, 'land'),
                    _buildShopGrid(shopSkies, 'sky'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryGreen, _accentTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Shop',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  _buildPointsDisplay(),
                ],
              ),
            ),
            const TabBar(
              dividerHeight: 0,
              indicatorColor: Colors.white,
              indicatorWeight: 3.0,
              indicatorSize: TabBarIndicatorSize.label,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: [
                Tab(text: 'Animals', icon: Icon(Icons.pets_rounded)),
                Tab(text: 'Lands', icon: Icon(Icons.landscape_rounded)),
                Tab(text: 'Skies', icon: Icon(Icons.wb_sunny_rounded)),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildLivePreview(UserModel user) {
    const double avatarRadius = 50.0;
    const double bannerHeight = 160.0;
    final skyAsset =
        'assets/images/background/${user.equippedSky.toLowerCase()}.png';
    final landAsset =
        'assets/images/background/${user.equippedLand.toLowerCase()}.png';
    final avatarBgColor = _colorFromHex(user.avatarBackgroundColor);

    return Container(
      height: bannerHeight + avatarRadius,
      padding: const EdgeInsets.all(20.0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: bannerHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(skyAsset, fit: BoxFit.cover),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Image.asset(landAsset, fit: BoxFit.fitWidth),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            child: Container(
              height: avatarRadius * 2,
              width: avatarRadius * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: avatarBgColor,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: GameWidget(game: AnimalAvatarGame(user.equippedAnimal)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPointsDisplay() {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        final points = userProvider.user?.points ?? 0;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.stars_rounded,
                color: Colors.yellowAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                points.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShopGrid(List<Map<String, dynamic>> items, String category) {
    return GridView.builder(
      padding: const EdgeInsets.all(16.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.75,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return ShopItem(
          name: item['name'],
          price: item['price'],
          isBought: item['isBought'],
          isEquipped: item['isEquipped'],
          category: category,
          onBuy:
              () => _handleBuy(context, category, item['name'], item['price']),
          onEquip: () => _handleEquip(context, category, item['name']),
        );
      },
    );
  }
}

class ShopItem extends StatefulWidget {
  final String name;
  final int price;
  final bool isBought;
  final bool isEquipped;
  final String category;
  final VoidCallback onBuy;
  final VoidCallback onEquip;

  const ShopItem({
    super.key,
    required this.name,
    required this.price,
    required this.isBought,
    required this.isEquipped,
    required this.category,
    required this.onBuy,
    required this.onEquip,
  });

  @override
  State<ShopItem> createState() => _ShopItemState();
}

class _ShopItemState extends State<ShopItem> {
  SpriteAnimation? _animation;
  SpriteAnimationTicker? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.category == 'animal') {
      _loadAnimation();
    }
  }

  Future<void> _loadAnimation() async {
    final spriteSheet = await Flame.images.load(
      getAnimalSpritePath(widget.name),
    );
    final spriteData = getAnimalSpriteAnimationData(widget.name);
    final animation = SpriteAnimation.fromFrameData(spriteSheet, spriteData);
    final ticker = animation.createTicker();
    if (mounted) {
      setState(() {
        _animation = animation;
        _ticker = ticker;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget imagePreview;
    if (widget.category == 'animal') {
      imagePreview =
          (_animation == null || _ticker == null)
              ? const Center(child: CircularProgressIndicator())
              : SpriteAnimationWidget(
                animation: _animation!,
                animationTicker: _ticker!,
                anchor: Anchor.center,
              );
    } else {
      imagePreview = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          "assets/images/background/${widget.name}.png",
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:
            widget.isEquipped
                ? Border.all(color: Colors.green.shade700, width: 2)
                : null,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.05),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: imagePreview,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    Text(
                      widget.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    if (!widget.isBought)
                      ElevatedButton.icon(
                        onPressed: widget.onBuy,
                        icon: const Icon(
                          Icons.shopping_bag_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: Text(
                          widget.price.toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange.shade600,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 0,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      )
                    else
                      ElevatedButton(
                        onPressed: widget.isEquipped ? null : widget.onEquip,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[700],
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey[200],
                          disabledForegroundColor: Colors.green[800],
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 0,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          widget.isEquipped ? "Equipped" : "Equip",
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.isEquipped)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
