import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class JoinStudyRoom extends StatefulWidget {
  const JoinStudyRoom({super.key});

  @override
  _JoinStudyRoomState createState() => _JoinStudyRoomState();
}

class _JoinStudyRoomState extends State<JoinStudyRoom> {
  final TextEditingController _roomCodeController = TextEditingController();
  bool _isLoading = false;

  // Colors matching Create Room / Focus Mode Theme
  final Color _primaryGreen = Colors.green[800]!;
  final Color _lightBackground = const Color(0xFFE8F5E9);

  @override
  void dispose() {
    _roomCodeController.dispose();
    super.dispose();
  }

  Future<void> _joinRoom() async {
    final String roomCode = _roomCodeController.text.trim().toUpperCase();

    // Basic validation
    if (roomCode.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a room code.')),
        );
      }
      return;
    }
    if (roomCode.length != 8) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Room code must be 8 characters long.')),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User not authenticated. Please log in.'),
          ),
        );
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    try {
      QuerySnapshot roomQuery =
          await FirebaseFirestore.instance
              .collection('rooms')
              .where('roomCode', isEqualTo: roomCode)
              .where('isPrivateStudy', isEqualTo: false)
              .limit(1)
              .get();

      if (!mounted) return;

      if (roomQuery.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Invalid room code or room is private. Please check and try again.',
            ),
          ),
        );
      } else {
        DocumentSnapshot roomDoc = roomQuery.docs.first;
        String roomId = roomDoc.id;
        List<dynamic> memberIds = List<dynamic>.from(
          roomDoc.get('memberIds') ?? [],
        );

        if (memberIds.contains(currentUser.uid)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'You are already a member of "${roomDoc.get('roomName')}".',
              ),
            ),
          );
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        } else {
          final WriteBatch batch = FirebaseFirestore.instance.batch();

          final roomRef = FirebaseFirestore.instance
              .collection('rooms')
              .doc(roomId);

          batch.update(roomRef, {
            'memberIds': FieldValue.arrayUnion([currentUser.uid]),
            'members.${currentUser.uid}': {
              'name': currentUser.displayName ?? 'Member',
              'score': 0,
            },
            'updatedAt': FieldValue.serverTimestamp(),
          });

          final userRef = FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid);

          batch.update(userRef, {
            'joinedRoomIds': FieldValue.arrayUnion([roomId]),
          });

          await batch.commit();

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Successfully joined room: "${roomDoc.get('roomName')}"!',
              ),
            ),
          );
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      print("Error joining room: $e");
      String errorMessage = 'Error joining room. Please try again.';
      if (e is FirebaseException && e.code == 'permission-denied') {
        errorMessage =
            'Permission denied. You may not have access to this room.';
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      // Matches Focus Mode: Body behind AppBar
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Join Room',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: _primaryGreen,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _primaryGreen),
          onPressed:
              _isLoading
                  ? null
                  : () {
                    Navigator.pushNamed(context, 'homepage');
                  },
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Container (Background for Icon)
            Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 40.0),
                  child: Icon(
                    Icons.login_rounded, // Changed icon to represent Joining
                    size: 60,
                    color: _primaryGreen,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),
                  Text(
                    'Enter Room Code',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _primaryGreen,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ask the room admin for the 8-character code.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 30),

                  // Room Code Input
                  TextFormField(
                    controller: _roomCodeController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 8,
                    style: const TextStyle(letterSpacing: 2.0),
                    decoration: _inputDecoration(
                      'Room Code (e.g. ABC123XY)',
                      Icons.vpn_key_outlined,
                    ).copyWith(
                      counterText: "", // Hide character counter
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Join Button
                  _isLoading
                      ? Center(
                        child: CircularProgressIndicator(color: _primaryGreen),
                      )
                      : ElevatedButton(
                        onPressed: _joinRoom,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 4,
                        ),
                        child: const Text(
                          'Join Room',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                  const SizedBox(height: 20),

                  // Helper Text
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10.0),
                    child: Text(
                      '• Codes are case-sensitive.\n',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method for consistent input styling
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[600]),
      prefixIcon: Icon(icon, color: _primaryGreen),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _primaryGreen, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.transparent),
      ),
    );
  }
}
