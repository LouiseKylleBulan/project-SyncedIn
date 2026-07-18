import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Shop', home: ShopCategories());
  }
}

class ShopCategories extends StatelessWidget {
  const ShopCategories({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Shop'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushNamed(context, 'homepage');
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            ShopButton(
              text: 'CATEGORY 1',
              isLocked: false,
              onTap: () {
                Navigator.pushNamed(context, 'shop');
              },
            ),
            SizedBox(height: 10),
            ShopButton(
              text: 'CATEGORY 2',
              isLocked: true,
              onTap: () {
                _showUnlockDialog(context);
              },
            ),
            SizedBox(height: 10),
            ShopButton(
              text: 'CATEGORY 3',
              isLocked: true,
              onTap: () {
                _showUnlockDialog(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUnlockDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Unlock Required'),
          content: Text('This category is locked. Unlock it to access.'),
          actions: <Widget>[
            TextButton(
              child: Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

class ShopButton extends StatelessWidget {
  final String text;
  final bool isLocked;
  final VoidCallback onTap;

  const ShopButton({
    super.key,
    required this.text,
    required this.isLocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: isLocked ? Colors.lightGreen : Colors.green,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(text, style: TextStyle(color: Colors.white, fontSize: 18)),
              if (isLocked) ...[
                SizedBox(width: 8),
                Icon(Icons.lock, color: Colors.white),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryPage extends StatelessWidget {
  const CategoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Category Page')),
      body: Center(child: Text('Welcome to the Category Page!')),
    );
  }
}
