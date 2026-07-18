import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:gemini_demo/services/gemini_service.dart';
import 'package:provider/provider.dart';
import 'package:gemini_demo/student_side/personal_room_page.dart';
import 'firebase_options.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:gemini_demo/student_side/badges.dart';
import 'package:gemini_demo/student_side/buy_history.dart';
import 'package:gemini_demo/student_side/create_room.dart';
import 'package:gemini_demo/student_side/dashboard.dart';
import 'package:gemini_demo/student_side/focus_mode.dart';
import 'package:gemini_demo/student_side/focus_mode_lock_list.dart';
import 'package:gemini_demo/student_side/join_room.dart';
import 'package:gemini_demo/student_side/loading_screen.dart';
import 'package:gemini_demo/student_side/login_page.dart';
import 'package:gemini_demo/student_side/profile.dart';
import 'package:gemini_demo/student_side/registration_page.dart';
import 'package:gemini_demo/student_side/room_main_page.dart';
import 'package:gemini_demo/student_side/settings.dart' as app_settings;
import 'package:gemini_demo/student_side/shop.dart';
import 'package:gemini_demo/student_side/shop_categories.dart';
import 'package:gemini_demo/student_side/streak.dart';
import 'package:gemini_demo/student_side/reviewer_display_page.dart';
import 'package:gemini_demo/student_side/take_exam_page.dart';
import 'package:gemini_demo/student_side/quiz_results_page.dart';
import 'package:gemini_demo/student_side/edit_quiz_page.dart';
import 'package:gemini_demo/student_side/edit_summary_page.dart';
import 'package:gemini_demo/student_side/personal_reviewer_display_page.dart';
import 'package:gemini_demo/student_side/note_editor_page.dart';
import 'providers/user_provider.dart';
import 'package:gemini_demo/providers/stopwatch_provider.dart';
import 'package:gemini_demo/providers/points_provider.dart';
import 'package:showcaseview/showcaseview.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await GeminiService.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => UserProvider(context)),
        ChangeNotifierProvider(create: (_) => PointsProvider()),
        ChangeNotifierProvider(create: (_) => StopwatchProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  DateTime? lastBackPressed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final stopwatchProvider = Provider.of<StopwatchProvider>(
      context,
      listen: false,
    );

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (stopwatchProvider.isRunning) {
        stopwatchProvider.pause();
      }
    }

    if (state == AppLifecycleState.resumed) {
      stopwatchProvider.resume();
    }

    if (state == AppLifecycleState.detached) {
      if (stopwatchProvider.isRunning) {
        stopwatchProvider.stop();
        stopwatchProvider.reset();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'SyncedIn',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return child ?? const SizedBox.shrink();
      },
      home: const AuthWrapper(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      routes: {
        'login': (context) => const LoginPage(),
        'registration': (context) => const RegistrationPage(),
        'homepage':
            (context) => ShowCaseWidget(builder: (context) => const Dashroom()),
        'loading': (context) => const LoadingScreen(),
        'badges': (context) => const BadgeList(),
        'purchase_history': (context) => PurchaseHistory(),
        'create_room': (context) => const CreateStudyRoom(),
        'focus_mode': (context) => const FocusMode(),
        'focus_mode_locklist': (context) => const LockList(),
        'join_room': (context) => const JoinStudyRoom(),
        'profile': (context) => const UserProfilePage(),
        'my_study_space': (context) => const MyStudySpacePage(),
        'room_nav': (context) => const RoomMainPage(),
        'room_nav_admin': (context) => const RoomMainPage(),
        'reviewer_display_page': (context) => const ReviewerDisplayPage(),
        'take_quiz_page': (context) => const TakeQuizPage(),
        'quiz_results_page': (context) => const QuizResultsPage(),
        'settings': (context) => const app_settings.Settings(),
        'shop_categories': (context) => ShopCategories(),
        'shop': (context) => ShopPage(),
        'streak': (context) => const CharacterScreen(),
        'personal_reviewer_display_page':
            (context) => const PersonalReviewerDisplayPage(),
        'note_editor_page':
            (context) => const NoteEditorPage(pageTitle: 'Edit Note'),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<fb_auth.User?>(
      stream: fb_auth.FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }
        if (authSnapshot.hasData) {
          return const Dashroom();
        } else {
          return const LoginPage();
        }
      },
    );
  }
}
