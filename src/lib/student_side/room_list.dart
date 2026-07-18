import 'package:flutter/material.dart';

class RoomListPage_Student extends StatefulWidget {
  const RoomListPage_Student({super.key});

  @override
  State<RoomListPage_Student> createState() => _RoomListPage_StudentState();
}

class _RoomListPage_StudentState extends State<RoomListPage_Student> {
  final List<String> dummyRooms = const [
    "Placeholder 1",
    "Placeholder 2",
    "Placeholder 3",
    "Placeholder 4",
    "Placeholder 5",
    "Placeholder 6",
    "Placeholder 7",
    "Placeholder 8",
    "Placeholder 9",
    "Placeholder 10",
  ];

  int currentQuarter = 1;
  int startYear = 2024;

  void _handleMenuAction(String action, String roomName) {
    debugPrint('$action clicked for $roomName');
  }

  void _changeQuarter(int delta) {
    setState(() {
      currentQuarter += delta;
      if (currentQuarter > 4) {
        currentQuarter = 1;
        startYear += 1;
      } else if (currentQuarter < 1) {
        currentQuarter = 4;
        startYear -= 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String schoolYearText = '$startYear-${startYear + 1}';
    String quarterText = 'QUARTER $currentQuarter';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.green),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'Rooms',
          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => _changeQuarter(-1),
                  icon: const Icon(Icons.arrow_left, color: Colors.green),
                ),
                Column(
                  children: [
                    Text(
                      schoolYearText,
                      style: const TextStyle(color: Colors.green, fontSize: 14),
                    ),
                    Text(
                      quarterText,
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => _changeQuarter(1),
                  icon: const Icon(Icons.arrow_right, color: Colors.green),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: dummyRooms.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(context, 'room_nav');
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade600,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dummyRooms[index],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Divider(
                                    thickness: 2,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.more_vert,
                                color: Colors.white,
                              ),
                              onSelected:
                                  (value) => _handleMenuAction(
                                    value,
                                    dummyRooms[index],
                                  ),
                              itemBuilder: (BuildContext context) {
                                return const [
                                  PopupMenuItem<String>(
                                    value: 'copy_link',
                                    child: Text('Copy Invite Link'),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Text('Edit'),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'archive',
                                    child: Text('Archive'),
                                  ),
                                ];
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
