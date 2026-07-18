import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RoomSettings extends StatefulWidget {
  final String roomId;
  const RoomSettings({super.key, required this.roomId});

  @override
  State<RoomSettings> createState() => _RoomSettingsState();
}

class _RoomSettingsState extends State<RoomSettings> {
  bool _isProcessing = false;

  Stream<DocumentSnapshot> _getRoomStream() {
    return FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .snapshots();
  }

  Future<void> _updateRoomField(String field, String newValue) async {
    if (newValue.trim().isEmpty) return;
    setState(() => _isProcessing = true);
    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .update({
            field: newValue.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Room updated successfully.")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error updating room: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showInputDialog(
    BuildContext context,
    String title,
    String field,
    String currentValue,
  ) {
    final TextEditingController controller = TextEditingController(
      text: currentValue,
    );
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: Text(title),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(labelText: "New $title"),
            ),
            actions: [
              TextButton(
                child: const Text("Cancel"),
                onPressed: () => Navigator.of(context).pop(),
              ),
              TextButton(
                child: const Text("Save"),
                onPressed: () {
                  Navigator.of(context).pop();
                  _updateRoomField(field, controller.text);
                },
              ),
            ],
          ),
    );
  }

  Future<void> _transferAdminPrivileges(
    String newAdminId,
    String newAdminName,
  ) async {
    setState(() => _isProcessing = true);
    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId)
          .update({
            'adminId': newAdminId,
            'adminName': newAdminName,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Admin privileges transferred successfully."),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error transferring privileges: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showTransferConfirmationDialog(String newAdminId, String newAdminName) {
    Navigator.of(context).pop();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Confirm Admin Transfer"),
            content: Text(
              'Are you sure you want to make "$newAdminName" the new admin?\n\nYou will lose your admin privileges. This action cannot be undone.',
            ),
            actions: [
              TextButton(
                child: const Text("Cancel"),
                onPressed: () => Navigator.of(context).pop(),
              ),
              TextButton(
                child: const Text(
                  "Confirm",
                  style: TextStyle(color: Colors.red),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  _transferAdminPrivileges(newAdminId, newAdminName);
                },
              ),
            ],
          ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '';
    List<String> names = name.split(' ');
    String initials = '';
    int numWords = names.length > 2 ? 2 : names.length;
    for (int i = 0; i < numWords; i++) {
      if (names[i].isNotEmpty) {
        initials += names[i][0];
      }
    }
    return initials.toUpperCase();
  }

  void _showMemberSelectionDialog() async {
    final currentAdminId = FirebaseAuth.instance.currentUser?.uid;
    if (currentAdminId == null) return;

    final roomSnapshot =
        await FirebaseFirestore.instance
            .collection('rooms')
            .doc(widget.roomId)
            .get();
    if (!roomSnapshot.exists || !mounted) return;

    final membersMap =
        roomSnapshot.data()?['members'] as Map<String, dynamic>? ?? {};

    final potentialAdmins =
        membersMap.entries
            .where((entry) => entry.key != currentAdminId)
            .toList();

    if (potentialAdmins.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "No other members are available to transfer ownership to.",
          ),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text("Select New Admin"),
            contentPadding: const EdgeInsets.only(top: 20.0),
            content: SizedBox(
              width: double.maxFinite,
              // Constrain the height to avoid layout errors on smaller screens
              height: MediaQuery.of(context).size.height * 0.4,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: potentialAdmins.length,
                itemBuilder: (context, index) {
                  final memberEntry = potentialAdmins[index];
                  final memberId = memberEntry.key;
                  final memberData = memberEntry.value as Map<String, dynamic>;
                  final memberName = memberData['name'] ?? 'Unknown Member';

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 4.0,
                    ),
                    child: Card(
                      elevation: 2.0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: ListTile(
                        title: Text(
                          memberName,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: Colors.grey,
                        ),
                        onTap:
                            () => _showTransferConfirmationDialog(
                              memberId,
                              memberName,
                            ),
                      ),
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                child: const Text("Cancel"),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    bool? confirm = await showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text("Delete Room"),
            content: const Text(
              "Are you sure you want to delete this room? This action cannot be undone and will remove the room for all members.",
            ),
            actions: [
              TextButton(
                child: const Text("Cancel"),
                onPressed: () => Navigator.of(context).pop(false),
              ),
              TextButton(
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.red),
                ),
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
    );
    if (confirm == true) {
      _deleteRoom();
    }
  }

  Future<void> _deleteRoom() async {
    if (!mounted) return;
    setState(() => _isProcessing = true);
    try {
      final roomRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomId);
      final roomSnapshot = await roomRef.get();
      if (!roomSnapshot.exists) {
        throw Exception("Room to delete not found.");
      }
      final memberIds = List<String>.from(
        roomSnapshot.data()?['memberIds'] ?? [],
      );
      final WriteBatch batch = FirebaseFirestore.instance.batch();
      for (final memberId in memberIds) {
        final userRef = FirebaseFirestore.instance
            .collection('users')
            .doc(memberId);
        batch.update(userRef, {
          'joinedRoomIds': FieldValue.arrayRemove([widget.roomId]),
          'createdRoomIds': FieldValue.arrayRemove([widget.roomId]),
        });
      }
      batch.delete(roomRef);
      await batch.commit();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Room successfully deleted.")),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error deleting room: $e")));
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _copyRoomCode(BuildContext context, String code) {
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("This is a private room with no code.")),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Room code copied to clipboard")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: StreamBuilder<DocumentSnapshot>(
        stream: _getRoomStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Room data not found."));
          }

          final roomData = snapshot.data!.data() as Map<String, dynamic>;
          final roomName = roomData['roomName'] ?? 'No Name';
          final roomSubject = roomData['subject'] ?? 'No Subject';
          final roomCode = roomData['roomCode'] ?? '';

          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit, color: Colors.green),
                    title: const Text("Change Room Name"),
                    subtitle: Text(roomName),
                    onTap:
                        _isProcessing
                            ? null
                            : () => _showInputDialog(
                              context,
                              "Room Name",
                              "roomName",
                              roomName,
                            ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.info_outline,
                      color: Colors.green,
                    ),
                    title: const Text("Change Room Subject"),
                    subtitle: Text(roomSubject),
                    onTap:
                        _isProcessing
                            ? null
                            : () => _showInputDialog(
                              context,
                              "Subject",
                              "subject",
                              roomSubject,
                            ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.copy, color: Colors.green),
                    title: const Text("Copy Room Code"),
                    subtitle: Text(
                      roomCode.isEmpty ? 'No Code (Private Room)' : roomCode,
                    ),
                    onTap:
                        _isProcessing
                            ? null
                            : () => _copyRoomCode(context, roomCode),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.supervisor_account,
                      color: Colors.orange,
                    ),
                    title: const Text("Transfer Admin Privileges"),
                    subtitle: const Text(
                      "Assign a new admin and lose your status",
                    ),
                    onTap: _isProcessing ? null : _showMemberSelectionDialog,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.delete_forever,
                      color: Colors.red,
                    ),
                    title: const Text(
                      "Delete Room",
                      style: TextStyle(color: Colors.red),
                    ),
                    subtitle: const Text("This action is permanent"),
                    onTap: _isProcessing ? null : () => _confirmDelete(context),
                  ),
                ],
              ),
              if (_isProcessing)
                Container(
                  color: Colors.black.withOpacity(0.3),
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          );
        },
      ),
    );
  }
}
