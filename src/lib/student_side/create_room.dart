import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class CreateStudyRoom extends StatefulWidget {
  const CreateStudyRoom({super.key});

  @override
  _CreateStudyRoomState createState() => _CreateStudyRoomState();
}

class _CreateStudyRoomState extends State<CreateStudyRoom> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _roomNameController = TextEditingController();
  final TextEditingController _sectionController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  String? _quarter;
  String? _schoolYear;
  bool _isPrivateStudy = false;
  bool _isLoading = false;

  // Colors matching Focus Mode / Dashboard Theme
  final Color _primaryGreen = Colors.green[800]!;
  final Color _lightBackground = const Color(0xFFE8F5E9);

  final List<String> _quarterOptions = const [
    'Quarter 1',
    'Quarter 2',
    'Quarter 3',
    'Quarter 4',
  ];

  List<String> _getSchoolYearOptions() {
    final int currentYear = DateTime.now().year;
    return List.generate(5, (index) {
      final year = currentYear - index;
      return '$year-${year + 1}';
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arguments =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (arguments != null && arguments.containsKey('isPersonal')) {
      setState(() {
        _isPrivateStudy = arguments['isPersonal'] as bool;
      });
    }
  }

  @override
  void dispose() {
    _roomNameController.dispose();
    _sectionController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  String _generateRoomCode() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(8, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))),
    );
  }

  Future<bool> _isRoomCodeUnique(String code) async {
    final querySnapshot =
        await FirebaseFirestore.instance
            .collection('rooms')
            .where('roomCode', isEqualTo: code)
            .limit(1)
            .get();
    return querySnapshot.docs.isEmpty;
  }

  Future<String> _getUniqueRoomCode() async {
    String roomCode;
    do {
      roomCode = _generateRoomCode();
    } while (!await _isRoomCodeUnique(roomCode));
    return roomCode;
  }

  Future<void> _createRoom() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not authenticated.')));
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final DocumentReference roomRef =
          FirebaseFirestore.instance.collection('rooms').doc();
      final String roomCode = _isPrivateStudy ? '' : await _getUniqueRoomCode();
      final String schoolYearQuarter = '${_schoolYear}_$_quarter';

      final Map<String, dynamic> roomData = {
        'roomId': roomRef.id,
        'roomName': _roomNameController.text.trim(),
        'section': _isPrivateStudy ? '' : _sectionController.text.trim(),
        'subject': _subjectController.text.trim(),
        'quarter': _quarter,
        'schoolYear': _schoolYear,
        'schoolYearQuarter': schoolYearQuarter,
        'roomCode': roomCode,
        'isPrivateStudy': _isPrivateStudy,
        'adminId': currentUser.uid,
        'adminName': currentUser.displayName ?? 'Admin',
        'memberIds': [currentUser.uid],
        'members': {
          currentUser.uid: {
            'name': currentUser.displayName ?? 'Admin',
            'score': 0,
          },
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await roomRef.set(roomData);

      final DocumentReference userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid);
      await userRef.update({
        'createdRoomIds': FieldValue.arrayUnion([roomRef.id]),
        'joinedRoomIds': FieldValue.arrayUnion([roomRef.id]),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_isPrivateStudy ? "Personal Study Room" : "Group Room"} created!',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating room: ${e.toString()}')),
        );
      }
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
    String appBarTitle =
        _isPrivateStudy ? 'New Personal Space' : 'New Group Room';
    String buttonText = _isPrivateStudy ? 'Create Space' : 'Launch Room';
    String subjectLabel = _isPrivateStudy ? 'Subject (Optional)' : 'Subject *';
    final schoolYearOptions = _getSchoolYearOptions();

    return Scaffold(
      backgroundColor: _lightBackground,
      // Matches Focus Mode: Body behind AppBar
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          appBarTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: _primaryGreen, // Matches Focus Mode icon color
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _primaryGreen),
          onPressed: () {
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
                    _isPrivateStudy
                        ? Icons.person_add_alt_1_rounded
                        : Icons.groups_rounded,
                    size: 60,
                    color: _primaryGreen,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTextFormField(
                      controller: _roomNameController,
                      label: 'Room Name',
                      icon: Icons.meeting_room_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildTextFormField(
                      controller: _subjectController,
                      label: subjectLabel,
                      icon: Icons.book_outlined,
                      validator: (value) {
                        if (!_isPrivateStudy &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Please enter a subject';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    if (!_isPrivateStudy)
                      _buildTextFormField(
                        controller: _sectionController,
                        label: 'Section (Optional)',
                        icon: Icons.class_outlined,
                      ),
                    if (!_isPrivateStudy) const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _schoolYear,
                            items:
                                schoolYearOptions.map((String year) {
                                  return DropdownMenuItem<String>(
                                    value: year,
                                    child: Text(
                                      year,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  );
                                }).toList(),
                            onChanged:
                                (value) => setState(() => _schoolYear = value),
                            decoration: _inputDecoration(
                              'School Year',
                              Icons.calendar_today_outlined,
                            ),
                            validator: (value) {
                              if (value == null) return 'Required';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _quarter,
                            items:
                                _quarterOptions.map((String quarter) {
                                  return DropdownMenuItem<String>(
                                    value: quarter,
                                    child: Text(
                                      quarter,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  );
                                }).toList(),
                            onChanged:
                                (value) => setState(() => _quarter = value),
                            decoration: _inputDecoration(
                              'Quarter',
                              Icons.pie_chart_outline,
                            ),
                            validator: (value) {
                              if (value == null) return 'Required';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    _isLoading
                        ? Center(
                          child: CircularProgressIndicator(
                            color: _primaryGreen,
                          ),
                        )
                        : ElevatedButton(
                          onPressed: _createRoom,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                30,
                              ), // Rounded for gamified look
                            ),
                            elevation: 4,
                          ),
                          child: Text(
                            buttonText,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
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
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: _inputDecoration(label, icon),
      validator: validator,
    );
  }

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
