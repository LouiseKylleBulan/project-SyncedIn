import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gemini_demo/student_side/reviewer.dart';
import 'package:gemini_demo/student_side/ranking.dart';
import 'package:gemini_demo/student_side/reviewer(admin).dart';
import 'package:gemini_demo/student_side/room_settings(admin).dart';
import 'package:gemini_demo/student_side/room_members_list.dart';

class RoomArguments {
  final String roomId;
  final String roomName;
  final String subject;
  final bool isPrivateStudy;
  final bool isAdmin;

  RoomArguments({
    required this.roomId,
    required this.roomName,
    required this.subject,
    required this.isPrivateStudy,
    required this.isAdmin,
  });
}

class RoomMainPage extends StatefulWidget {
  const RoomMainPage({super.key});

  @override
  State<RoomMainPage> createState() => _RoomMainPageState();
}

class _RoomMainPageState extends State<RoomMainPage> {
  int _currentIndex = 0;
  RoomArguments? _roomArgs;
  bool _isProcessing = false;

  List<Widget> _pages = [];
  List<BottomNavigationBarItem> _navBarItems = [];

  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments;

    if (_roomArgs == null) {
      if (args is Map) {
        _roomArgs = RoomArguments(
          roomId: args['roomId'] as String? ?? 'error_id',
          roomName: args['roomName'] as String? ?? 'Error Room',
          subject: args['subject'] as String? ?? 'No Subject',
          isPrivateStudy: args['isPrivateStudy'] as bool? ?? false,
          isAdmin: args['isAdmin'] as bool? ?? false,
        );
      } else if (args is RoomArguments) {
        _roomArgs = args;
      } else {
        _roomArgs = RoomArguments(
          roomId: 'fallback_id',
          roomName: 'Room',
          subject: 'Details not found',
          isPrivateStudy: false,
          isAdmin: false,
        );
      }
      _initializePagesAndNavBarItems();
    }
  }

  void _initializePagesAndNavBarItems() {
    if (_roomArgs == null) return;

    if (_roomArgs!.isAdmin) {
      // ADMIN VIEW
      _pages = [
        Reviewer_admin(roomId: _roomArgs!.roomId),
        // UPDATED: Uses the unified list widget
        RoomMembersList(roomId: _roomArgs!.roomId),
        Ranking(roomId: _roomArgs!.roomId),
        RoomSettings(roomId: _roomArgs!.roomId),
      ];
      _navBarItems = const [
        BottomNavigationBarItem(
          icon: Icon(Icons.assignment_turned_in_outlined),
          activeIcon: Icon(Icons.assignment_turned_in),
          label: 'Materials',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.groups_outlined),
          activeIcon: Icon(Icons.groups),
          label: 'Members',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.emoji_events_outlined),
          activeIcon: Icon(Icons.emoji_events),
          label: 'Ranking',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings_applications_outlined),
          activeIcon: Icon(Icons.settings_applications),
          label: 'Settings',
        ),
      ];
    } else {
      // STUDENT VIEW
      _pages = [
        Reviewer(roomId: _roomArgs!.roomId),
        // UPDATED: Uses the unified list widget
        RoomMembersList(roomId: _roomArgs!.roomId),
        Ranking(roomId: _roomArgs!.roomId),
      ];
      _navBarItems = const [
        BottomNavigationBarItem(
          icon: Icon(Icons.library_books_outlined),
          activeIcon: Icon(Icons.library_books),
          label: 'Materials',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.groups_3_outlined),
          activeIcon: Icon(Icons.groups_3),
          label: 'Members',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.emoji_events_outlined),
          activeIcon: Icon(Icons.emoji_events),
          label: 'Ranking',
        ),
      ];
    }
    if (mounted) setState(() {});
  }

  Future<void> _leaveGroup() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _roomArgs == null) return;

    setState(() => _isProcessing = true);

    try {
      final firestore = FirebaseFirestore.instance;
      final roomRef = firestore.collection('rooms').doc(_roomArgs!.roomId);
      final userRef = firestore.collection('users').doc(user.uid);

      WriteBatch batch = firestore.batch();

      batch.update(roomRef, {
        'memberIds': FieldValue.arrayRemove([user.uid]),
        'members.${user.uid}': FieldValue.delete(),
      });

      batch.update(userRef, {
        'joinedRoomIds': FieldValue.arrayRemove([_roomArgs!.roomId]),
      });

      await batch.commit();

      if (!mounted) return;
      Navigator.of(context).pop(); // Close dialog
      Navigator.of(context).pop(); // Exit room page
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('You have left the group.'),
          backgroundColor: _primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to leave group: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // Admin deletion logic (likely also called from RoomSettings, but kept here for safety)
  Future<void> _deleteGroup() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _roomArgs == null) return;

    setState(() => _isProcessing = true);

    try {
      final firestore = FirebaseFirestore.instance;
      final roomRef = firestore.collection('rooms').doc(_roomArgs!.roomId);
      final adminUserRef = firestore.collection('users').doc(user.uid);

      final roomSnapshot = await roomRef.get();
      if (!roomSnapshot.exists) throw Exception("Room no longer exists.");
      final memberIds = List<String>.from(
        roomSnapshot.data()?['memberIds'] ?? [],
      );

      WriteBatch batch = firestore.batch();

      batch.delete(roomRef);

      batch.update(adminUserRef, {
        'createdRoomIds': FieldValue.arrayRemove([_roomArgs!.roomId]),
        'joinedRoomIds': FieldValue.arrayRemove([_roomArgs!.roomId]),
      });

      for (final memberId in memberIds) {
        if (memberId != user.uid) {
          final memberRef = firestore.collection('users').doc(memberId);
          batch.update(memberRef, {
            'joinedRoomIds': FieldValue.arrayRemove([_roomArgs!.roomId]),
          });
        }
      }

      await batch.commit();

      if (!mounted) return;
      Navigator.of(context).pop(); // Close dialog
      Navigator.of(context).pop(); // Exit room page
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('The group has been successfully deleted.'),
          backgroundColor: _primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete group: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showLeaveConfirmationDialog() {
    if (_roomArgs == null) return;

    final bool isAdmin = _roomArgs!.isAdmin;
    final title = isAdmin ? 'Delete Group' : 'Leave Group';
    final content =
        isAdmin
            ? 'Are you sure you want to permanently delete this group? This will remove it for all members and cannot be undone.'
            : 'Are you sure you want to leave this group?';
    final actionText = isAdmin ? 'Delete' : 'Leave';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(title),
          content: Text(content),
          actions: <Widget>[
            TextButton(
              child: Text('Cancel', style: TextStyle(color: _primaryGreen)),
              onPressed:
                  _isProcessing ? null : () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade400,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed:
                  _isProcessing
                      ? null
                      : () {
                        if (isAdmin) {
                          _deleteGroup();
                        } else {
                          _leaveGroup();
                        }
                      },
              child:
                  _isProcessing
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : Text(actionText),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCustomHeader() {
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _roomArgs!.roomName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _roomArgs!.subject,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Only show the exit icon in the header for students.
              // Admins have settings tab to handle deletion.
              if (!_roomArgs!.isAdmin)
                IconButton(
                  icon: Icon(
                    Icons.exit_to_app_rounded,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  tooltip: 'Leave Group',
                  onPressed: _showLeaveConfirmationDialog,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_roomArgs == null || _navBarItems.isEmpty) {
      return Scaffold(
        backgroundColor: _lightBackground,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: _lightBackground,
      body: Column(
        children: [
          _buildCustomHeader(),
          Expanded(child: IndexedStack(index: _currentIndex, children: _pages)),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            if (mounted) {
              setState(() {
                _currentIndex = index;
              });
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: _primaryGreen,
          unselectedItemColor: Colors.grey[400],
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 12,
          ),
          elevation: 0,
          items: _navBarItems,
        ),
      ),
    );
  }
}
