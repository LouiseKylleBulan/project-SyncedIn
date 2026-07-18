import 'package:flutter/material.dart';

class LockList extends StatefulWidget {
  const LockList({super.key});

  @override
  State<LockList> createState() => _LockListState();
}

class _LockListState extends State<LockList> {
  // Tracks whether each app is selected
  List<bool> appSelections = [false, false, false, false];

  // Placeholder app names
  List<String> appNames = ['Facebook', 'YouTube', 'Instagram', 'TikTok'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Text(
              'Select an app to block:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 20),
            ...List.generate(appNames.length, (index) {
              return GestureDetector(
                onTap: () {
                  setState(() {
                    appSelections[index] = !appSelections[index];
                  });
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.green),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(color: Colors.green),
                          ),
                        ),
                        child: Center(
                          child:
                              appSelections[index]
                                  ? const Icon(Icons.check, color: Colors.green)
                                  : const SizedBox.shrink(),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            appNames[index],
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                // Handle save logic here
                final selectedApps =
                    appNames
                        .asMap()
                        .entries
                        .where((entry) => appSelections[entry.key])
                        .map((entry) => entry.value)
                        .toList();

                showDialog(
                  context: context,
                  builder:
                      (context) => AlertDialog(
                        title: const Text('Apps Blocked'),
                        content: Text('Blocked: ${selectedApps.join(', ')}'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 15,
                ),
              ),
              child: const Text(
                'SAVE',
                style: TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
