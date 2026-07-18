import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showcaseview/showcaseview.dart';
import '/services/daily_login_points_service.dart';
import './daily_login_popup.dart';

class Room {
  final String id;
  final String name;
  final String subject;
  final String? schoolYearQuarter;
  final String roomCode;
  final String adminId;
  final List<dynamic> memberIds;
  final bool isPrivateStudy;

  Room({
    required this.id,
    required this.name,
    required this.subject,
    this.schoolYearQuarter,
    required this.roomCode,
    required this.adminId,
    required this.memberIds,
    required this.isPrivateStudy,
  });

  factory Room.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Room(
      id: doc.id,
      name: data['roomName'] ?? 'Unnamed Room',
      subject: data['subject'] ?? 'No Subject',
      schoolYearQuarter: data['schoolYearQuarter'],
      roomCode: data['roomCode'] ?? '',
      adminId: data['adminId'] ?? '',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      isPrivateStudy: data['isPrivateStudy'] ?? false,
    );
  }
}

class Dashroom extends StatefulWidget {
  const Dashroom({super.key});

  @override
  State<Dashroom> createState() => _DashroomState();
}

class _DashroomState extends State<Dashroom> {
  int _activeStep = 0;
  final int _totalSteps = 7;

  Future<void> _disableOnboardingPermanently(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showOnboarding', false);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Tutorial will not be shown again."),
          duration: Duration(seconds: 2),
        ),
      );
      try {
        ShowCaseWidget.of(context).dismiss();
      } catch (_) {}
    }
  }

  void _skipOnboarding(BuildContext context) {
    try {
      ShowCaseWidget.of(context).dismiss();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ShowCaseWidget(
      blurValue: 1,
      disableBarrierInteraction: true,
      onStart: (index, key) {
        setState(() {
          _activeStep = index ?? 0;
        });
      },
      globalFloatingActionWidget: (showcaseContext) {
        if (_activeStep == _totalSteps - 1) {
          return const FloatingActionWidget(child: SizedBox.shrink());
        }

        return FloatingActionWidget(
          left: 20,
          bottom: 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(
                onPressed: () => _skipOnboarding(showcaseContext),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  foregroundColor: Colors.white.withOpacity(0.75),
                ),
                child: Text(
                  'Skip Tutorial',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white.withOpacity(0.75),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _disableOnboardingPermanently(showcaseContext),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                  foregroundColor: Colors.white.withOpacity(0.5),
                ),
                child: const Text(
                  "Don't show again",
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        );
      },
      builder: (context) => const _DashroomContent(),
    );
  }
}

class _DashroomContent extends StatefulWidget {
  const _DashroomContent();

  @override
  State<_DashroomContent> createState() => _DashroomContentState();
}

class _DashroomContentState extends State<_DashroomContent> {
  final GlobalKey _pointsKey = GlobalKey();
  final GlobalKey _profileKey = GlobalKey();
  final GlobalKey _quarterSelectorKey = GlobalKey();
  final GlobalKey _studySpaceKey = GlobalKey();
  final GlobalKey _joinedRoomKey = GlobalKey();
  final GlobalKey _managedRoomKey = GlobalKey();
  final GlobalKey _fabKey = GlobalKey();

  late int _currentQuarter;
  late String _selectedSchoolYear;
  List<String> _schoolYearOptions = [];

  User? _currentUser;
  Stream<List<Room>>? _managedGroupRoomsStream;
  Stream<List<Room>>? _joinedGroupRoomsStream;
  bool _showcaseInitiated = false;

  final Color _primaryGreen = Colors.green[700]!;
  final Color _accentTeal = Colors.teal[600]!;
  final Color _lightBackground = const Color(0xFFF1F8E9);

  @override
  void initState() {
    super.initState();
    _initializeDateAndOptions();
    _currentUser = FirebaseAuth.instance.currentUser;

    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (mounted) {
        setState(() {
          _currentUser = user;
          if (_currentUser != null) {
            _awardDailyLoginPoints();
            _loadGroupRoomsData();
          } else {
            _managedGroupRoomsStream = null;
            _joinedGroupRoomsStream = null;
          }
        });
      }
    });
  }

  Future<void> _startShowcase() async {
    final prefs = await SharedPreferences.getInstance();
    final bool shouldShow = prefs.getBool('showOnboarding') ?? true;

    if (!shouldShow) return;

    if (_showcaseInitiated || !mounted) return;
    _showcaseInitiated = true;

    final keys = [
      _pointsKey,
      _profileKey,
      _quarterSelectorKey,
      _studySpaceKey,
      _joinedRoomKey,
      _managedRoomKey,
      _fabKey,
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          ShowCaseWidget.of(context).startShowCase(keys);
        } catch (e) {
          debugPrint("Showcase start error: $e");
        }
      }
    });
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showOnboarding', false);
    if (mounted) {
      ShowCaseWidget.of(context).dismiss();
    }
  }

  Widget _buildShowcase({
    required GlobalKey key,
    required Widget child,
    required String description,
    String? title,
    required int stepIndex,
    required int totalSteps,
    ShapeBorder? targetShapeBorder,
    BorderRadius? targetBorderRadius,
    TooltipPosition? tooltipPosition,
  }) {
    return Showcase.withWidget(
      key: key,
      targetShapeBorder: targetShapeBorder ?? const RoundedRectangleBorder(),
      targetBorderRadius: targetBorderRadius,
      tooltipPosition: tooltipPosition,
      disposeOnTap: false,
      onTargetClick: () {},
      container: Container(
        width: 300,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (stepIndex > 0)
                  TextButton(
                    onPressed: () {
                      ShowCaseWidget.of(context).previous();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey[600],
                    ),
                    child: const Text("Previous"),
                  )
                else
                  const SizedBox(width: 60),
                if (stepIndex < totalSteps - 1)
                  ElevatedButton(
                    onPressed: () {
                      ShowCaseWidget.of(context).next();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text("Next"),
                  )
                else
                  ElevatedButton(
                    onPressed: _completeOnboarding,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text("Done"),
                  ),
              ],
            ),
          ],
        ),
      ),
      child: child,
    );
  }

  void _awardDailyLoginPoints() async {
    if (_currentUser == null || !mounted) return;
    final result = await DailyLoginPointsService(
      user: _currentUser!,
    ).awardPoints(context);
    if (!mounted) return;

    if (result.awarded) {
      showDialog(
        context: context,
        builder:
            (context) => DailyLoginPopup(
              pointsEarned: result.pointsEarned,
              streak: result.currentStreak,
            ),
      );
    }
  }

  void _initializeDateAndOptions() {
    final now = DateTime.now();
    final int currentYear = now.year;

    _schoolYearOptions = List.generate(5, (index) {
      final year = currentYear - index;
      return '$year-${year + 1}';
    });

    _selectedSchoolYear = _schoolYearOptions.first;

    if (now.month >= 8 && now.month <= 10) {
      _currentQuarter = 1;
    } else if (now.month >= 11 || now.month == 1) {
      _currentQuarter = 2;
    } else if (now.month >= 2 && now.month <= 4) {
      _currentQuarter = 3;
    } else {
      _currentQuarter = 4;
    }
  }

  String get _schoolYearQuarterQuery =>
      '${_selectedSchoolYear}_Quarter $_currentQuarter';

  void _loadGroupRoomsData() {
    if (_currentUser == null) return;

    final schoolYearQuarterQuery = _schoolYearQuarterQuery;

    _managedGroupRoomsStream = FirebaseFirestore.instance
        .collection('rooms')
        .where('adminId', isEqualTo: _currentUser!.uid)
        .where('isPrivateStudy', isEqualTo: false)
        .where('schoolYearQuarter', isEqualTo: schoolYearQuarterQuery)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Room.fromFirestore(doc)).toList(),
        );

    _joinedGroupRoomsStream = FirebaseFirestore.instance
        .collection('rooms')
        .where('memberIds', arrayContains: _currentUser!.uid)
        .where('isPrivateStudy', isEqualTo: false)
        .where('schoolYearQuarter', isEqualTo: schoolYearQuarterQuery)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => Room.fromFirestore(doc))
                  .where((room) => room.adminId != _currentUser!.uid)
                  .toList(),
        );

    if (mounted) {
      setState(() {});
    }
  }

  void _changeQuarter(bool next) {
    setState(() {
      if (next) {
        _currentQuarter++;
        if (_currentQuarter > 4) {
          _currentQuarter = 1;
        }
      } else {
        _currentQuarter--;
        if (_currentQuarter < 1) {
          _currentQuarter = 4;
        }
      }
      _loadGroupRoomsData();
    });
  }

  void _showYearPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          height: 280,
          child: Column(
            children: [
              Text(
                "Select School Year",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: _schoolYearOptions.length,
                  itemBuilder: (context, index) {
                    final year = _schoolYearOptions[index];
                    final isSelected = year == _selectedSchoolYear;
                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? _primaryGreen.withOpacity(0.1)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListTile(
                        title: Text(
                          year,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                isSelected ? _primaryGreen : Colors.grey[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        onTap: () {
                          setState(() {
                            _selectedSchoolYear = year;
                          });
                          _loadGroupRoomsData();
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const sectionSpacing = 20.0;
    const topPadding = 10.0;
    const int totalSteps = 7;

    return Scaffold(
      backgroundColor: _lightBackground,
      appBar: AppBar(
        title: const Text(
          'Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          if (_currentUser != null)
            _buildShowcase(
              key: _pointsKey,
              stepIndex: 0,
              totalSteps: totalSteps,
              title: 'Points',
              description:
                  'Track your points here. Earn them by logging in daily and participating in activities.',
              child: StreamBuilder<DocumentSnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection('users')
                        .doc(_currentUser!.uid)
                        .snapshots(),
                builder: (context, snapshot) {
                  int points = 0;
                  if (snapshot.hasData && snapshot.data!.exists) {
                    points =
                        (snapshot.data!.data()
                            as Map<String, dynamic>?)?['points'] ??
                        0;
                  }

                  return Container(
                    margin: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 8,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.stars_rounded,
                          color: Colors.yellowAccent,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          points.toString(),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          _buildShowcase(
            key: _profileKey,
            stepIndex: 1,
            totalSteps: totalSteps,
            title: 'Profile',
            description:
                'Tap here to view your profile, achievements, and earned badges.',
            targetShapeBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: IconButton(
                icon: const Icon(Icons.account_circle, size: 28),
                onPressed: () => Navigator.pushNamed(context, 'profile'),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder(
        future:
            (_currentUser != null &&
                    !_showcaseInitiated &&
                    _joinedGroupRoomsStream != null &&
                    _managedGroupRoomsStream != null)
                ? Future.wait([
                  _joinedGroupRoomsStream!.first,
                  _managedGroupRoomsStream!.first,
                ])
                : Future.value(null),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.data != null) {
            _startShowcase();
          }
          return Stack(
            children: [
              Container(
                height: 100,
                decoration: BoxDecoration(
                  color: _primaryGreen,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: topPadding),
                    _buildQuarterSelector(totalSteps: totalSteps),
                    const SizedBox(height: 30),
                    if (_currentUser == null)
                      const Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 10),
                              Text("Loading user data..."),
                            ],
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.only(top: 8),
                          children: [
                            _buildPointsCard(),
                            const SizedBox(height: sectionSpacing),
                            _buildMyStudySpaceCard(totalSteps: totalSteps),
                            const SizedBox(height: sectionSpacing),
                            _buildSectionStream(
                              "Joined Rooms",
                              _joinedGroupRoomsStream,
                              'room_nav',
                              "No joined rooms this term.",
                              showcaseKey: _joinedRoomKey,
                              stepIndex: 4,
                              totalSteps: totalSteps,
                            ),
                            const SizedBox(height: sectionSpacing),
                            _buildSectionStream(
                              "Managed Rooms",
                              _managedGroupRoomsStream,
                              'room_nav_admin',
                              "No rooms managed this term.",
                              showcaseKey: _managedRoomKey,
                              stepIndex: 5,
                              totalSteps: totalSteps,
                            ),
                            const SizedBox(height: 80),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: _buildShowcase(
        key: _fabKey,
        stepIndex: 6,
        totalSteps: totalSteps,
        title: 'Quick Actions',
        description:
            'Tap here to create a room, join a room, upload files, and more.',
        targetShapeBorder: const CircleBorder(),
        child: SpeedDial(
          icon: Icons.add_rounded,
          activeIcon: Icons.close_rounded,
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.white,
          overlayColor: Colors.black,
          overlayOpacity: 0.4,
          spacing: 12,
          spaceBetweenChildren: 8,
          children: [
            SpeedDialChild(
              child: const Icon(Icons.upload_file_rounded),
              label: "Upload Personal File",
              onTap: () => Navigator.pushNamed(context, 'my_study_space'),
            ),
            SpeedDialChild(
              child: const Icon(Icons.group_add_rounded),
              label: "Create Group Room",
              onTap: () async {
                await Navigator.pushNamed(
                  context,
                  'create_room',
                  arguments: {'isPersonal': false},
                );
                if (mounted) _loadGroupRoomsData();
              },
            ),
            SpeedDialChild(
              child: const Icon(Icons.login_rounded),
              label: "Join Group Room",
              onTap: () async {
                await Navigator.pushNamed(context, 'join_room');
                if (mounted) _loadGroupRoomsData();
              },
            ),
            SpeedDialChild(
              child: const Icon(Icons.timer_rounded),
              label: "Focus Mode",
              onTap: () => Navigator.pushNamed(context, 'focus_mode'),
            ),
            SpeedDialChild(
              child: const Icon(Icons.store_rounded),
              label: "Shop",
              onTap: () => Navigator.pushNamed(context, 'shop'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPointsCard() {
    return StreamBuilder<DocumentSnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('users')
              .doc(_currentUser!.uid)
              .snapshots(),
      builder: (context, snapshot) {
        int points = 0;
        if (snapshot.hasData && snapshot.data!.exists) {
          points =
              (snapshot.data!.data() as Map<String, dynamic>?)?['points'] ?? 0;
        }

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_primaryGreen, _accentTeal],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _primaryGreen.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    size: 32,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Total Points",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                    Text(
                      "$points",
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () async {
                    final userRef = FirebaseFirestore.instance
                        .collection('users')
                        .doc(_currentUser!.uid);
                    await userRef.update({'points': FieldValue.increment(10)});
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text("Test +10"),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyStudySpaceCard({required int totalSteps}) {
    return _buildShowcase(
      key: _studySpaceKey,
      stepIndex: 3,
      totalSteps: totalSteps,
      title: 'Personal Study Space',
      description:
          'This is your private area. Upload and manage your personal study materials and reviewers here.',
      targetBorderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: () => Navigator.pushNamed(context, 'my_study_space'),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.folder_shared_rounded,
                    color: Colors.orange.shade700,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "My Study Space",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Private reviewers & files",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.grey.shade300,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuarterSelector({required int totalSteps}) {
    return _buildShowcase(
      key: _quarterSelectorKey,
      stepIndex: 2,
      totalSteps: totalSteps,
      title: 'Select Term',
      description:
          'Use the arrows to switch between quarters. Tap the middle to change the school year.',
      targetBorderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: Icon(
                Icons.chevron_left_rounded,
                size: 32,
                color: _primaryGreen,
              ),
              onPressed: () => _changeQuarter(false),
            ),
            GestureDetector(
              onTap: _showYearPicker,
              child: Column(
                children: [
                  Text(
                    _selectedSchoolYear,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "QUARTER $_currentQuarter",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.chevron_right_rounded,
                size: 32,
                color: _primaryGreen,
              ),
              onPressed: () => _changeQuarter(true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionStream(
    String title,
    Stream<List<Room>>? roomsStream,
    String routeName,
    String emptyMessage, {
    required GlobalKey showcaseKey,
    required int stepIndex,
    required int totalSteps,
  }) {
    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
        ),
        StreamBuilder<List<Room>>(
          stream: roomsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            }
            if (snapshot.hasError) {
              return SizedBox(
                height: 120,
                child: Center(
                  child: Text(
                    'Error loading rooms',
                    style: TextStyle(color: Colors.red.shade300),
                  ),
                ),
              );
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.layers_clear_outlined,
                        color: Colors.grey.shade300,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        emptyMessage,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            List<Room> rooms = snapshot.data!;
            return _buildRoomListHorizontal(rooms, routeName);
          },
        ),
      ],
    );

    String showcaseTitle =
        showcaseKey == _joinedRoomKey ? 'Joined Rooms' : 'Managed Rooms';
    String showcaseDescription =
        showcaseKey == _joinedRoomKey
            ? 'Rooms you have joined appear here.'
            : 'Rooms you created appear here.';
    TooltipPosition? tooltipPosition =
        showcaseKey == _managedRoomKey ? TooltipPosition.top : null;

    return _buildShowcase(
      key: showcaseKey,
      stepIndex: stepIndex,
      totalSteps: totalSteps,
      title: showcaseTitle,
      description: showcaseDescription,
      targetBorderRadius: BorderRadius.circular(16),
      tooltipPosition: tooltipPosition,
      child: content,
    );
  }

  Widget _buildRoomListHorizontal(List<Room> rooms, String routeName) {
    return SizedBox(
      height: 140,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: rooms.length,
        itemBuilder: (context, index) {
          return _buildRoomCard(rooms[index], index, routeName);
        },
      ),
    );
  }

  Widget _buildRoomCard(Room room, int index, String routeName) {
    final gradients = [
      [Colors.green.shade400, Colors.green.shade700],
      [Colors.teal.shade400, Colors.teal.shade700],
      [Colors.blue.shade400, Colors.blue.shade700],
      [Colors.indigo.shade400, Colors.indigo.shade700],
    ];
    final gradient = gradients[index % gradients.length];
    String displayCode =
        room.roomCode.isEmpty ? "Private" : "Code: ${room.roomCode}";

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          routeName,
          arguments: {
            'roomId': room.id,
            'roomName': room.name,
            'roomCode': room.roomCode,
            'subject': room.subject,
            'isPrivateStudy': room.isPrivateStudy,
            'isAdmin': room.adminId == _currentUser?.uid,
          },
        );
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient[1].withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -10,
              bottom: -10,
              child: Icon(
                Icons.book_rounded,
                size: 80,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      displayCode,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    room.subject,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    room.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
