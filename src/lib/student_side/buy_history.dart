import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Purchases',
      home: PurchaseHistory(),
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
    );
  }
}

class PurchaseHistory extends StatelessWidget {
  final List<Map<String, dynamic>> purchases = [
    {'title': 'Purchase 1', 'purchaseDate': '2023-10-26', 'item': 'Item A', 'cost': '₱100'},
    {'title': 'Purchase 2', 'purchaseDate': '2023-10-27', 'item': 'Item B', 'cost': '₱150'},
    {'title': 'Purchase 3', 'purchaseDate': '2023-10-28', 'item': 'Item C', 'cost': '₱200'},
    {'title': 'Purchase 4', 'purchaseDate': '2023-10-29', 'item': 'Item D', 'cost': '₱120'},
    {'title': 'Purchase 5', 'purchaseDate': '2023-10-30', 'item': 'Item E', 'cost': '₱180'},
    {'title': 'Purchase 6', 'purchaseDate': '2023-10-31', 'item': 'Item F', 'cost': '₱250'},
  ];

  // const PurchaseHistory({super.key}); AMO NI ANG ORIG
  PurchaseHistory({super.key}); //GIN HIMO KO LNG NI PARA WAY ERROR

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Purchases', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.green[700],
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView.builder(
        itemCount: purchases.length,
        itemBuilder: (context, index) {
          return PurchaseCard(
            purchase: purchases[index],
            onTap: () {
              _showPurchaseDetails(context, purchases[index]);
            },
          );
        },
      ),
    );
  }

  void _showPurchaseDetails(BuildContext context, Map<String, dynamic> purchase) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(purchase['title']),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Purchase Date: ${purchase['purchaseDate']}'),
              Text('Item: ${purchase['item']}'),
              Text('Cost: ${purchase['cost']}'),
            ],
          ),
          actions: [
            TextButton(
              child: Text('Close', style: TextStyle(color: Colors.green[700])),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}

class PurchaseCard extends StatelessWidget {
  final Map<String, dynamic> purchase;
  final VoidCallback onTap;

  const PurchaseCard({super.key, required this.purchase, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      color: Colors.green[50], // Light green background
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(Icons.shopping_cart, color: Colors.green[700]),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  purchase['title'],
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green[800]),
                  textAlign: TextAlign.left, // Left aligned
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
