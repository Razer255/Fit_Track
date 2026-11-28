import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/exercises_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/summary_screen.dart';
import 'screens/trainer_chat_screen.dart';
import 'services/activity_tracking_service.dart';
import 'services/exercise_repository.dart';
import 'services/storage_service.dart';
import 'services/trainer_llm_service.dart';
import 'theme/app_theme.dart';
import 'widgets/floating_pill_nav.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);
  final trackingService = ActivityTrackingService(storage);
  final exerciseRepository = ExerciseRepository();
  final llmService = GeminiTrainerService();

  // Preload gym exercise library & live sensors asynchronously.
  exerciseRepository.load();
  trackingService.startLiveSensors();

  runApp(
    FitRingApp(
      storageService: storage,
      trackingService: trackingService,
      exerciseRepository: exerciseRepository,
      llmService: llmService,
    ),
  );
}

class FitRingApp extends StatelessWidget {
  const FitRingApp({
    super.key,
    required this.storageService,
    required this.trackingService,
    required this.exerciseRepository,
    required this.llmService,
  });

  final StorageService storageService;
  final ActivityTrackingService trackingService;
  final ExerciseRepository exerciseRepository;
  final TrainerLlmService llmService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '.CoreArc',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.oledDark,
      builder: (context, child) {
        return ColoredBox(
          color: const Color(0xFF0A0A0C),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      home: _AppRoot(
        storageService: storageService,
        trackingService: trackingService,
        exerciseRepository: exerciseRepository,
        llmService: llmService,
      ),
    );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot({
    required this.storageService,
    required this.trackingService,
    required this.exerciseRepository,
    required this.llmService,
  });

  final StorageService storageService;
  final ActivityTrackingService trackingService;
  final ExerciseRepository exerciseRepository;
  final TrainerLlmService llmService;

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  late bool _showOnboarding;

  @override
  void initState() {
    super.initState();
    _showOnboarding = !widget.trackingService.profile.onboardingComplete;
  }

  @override
  Widget build(BuildContext context) {
    if (_showOnboarding) {
      return OnboardingScreen(
        trackingService: widget.trackingService,
        onComplete: () => setState(() => _showOnboarding = false),
      );
    }
    return HomeShell(
      storageService: widget.storageService,
      trackingService: widget.trackingService,
      exerciseRepository: widget.exerciseRepository,
      llmService: widget.llmService,
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.storageService,
    required this.trackingService,
    required this.exerciseRepository,
    required this.llmService,
  });

  final StorageService storageService;
  final ActivityTrackingService trackingService;
  final ExerciseRepository exerciseRepository;
  final TrainerLlmService llmService;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  final Set<int> _visitedTabs = {0};
  String? _pendingTrainerPrompt;

  void _selectTab(int idx) {
    setState(() {
      _currentIndex = idx;
      _visitedTabs.add(idx);
    });
  }

  void _openTrainerWithPrompt(String prompt) {
    setState(() {
      _pendingTrainerPrompt = prompt;
      _currentIndex = 1;
      _visitedTabs.add(1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          SummaryScreen(
            trackingService: widget.trackingService,
            onOpenTrainerWithPrompt: _openTrainerWithPrompt,
          ),
          if (_visitedTabs.contains(1))
            TrainerChatScreen(
              trackingService: widget.trackingService,
              exerciseRepository: widget.exerciseRepository,
              storageService: widget.storageService,
              llmService: widget.llmService,
              pendingPrompt: _pendingTrainerPrompt,
              onPendingPromptConsumed: () => _pendingTrainerPrompt = null,
              onOpenProfileTab: () => _selectTab(3),
            )
          else
            const SizedBox.shrink(),
          if (_visitedTabs.contains(2))
            ExercisesScreen(
              repository: widget.exerciseRepository,
              onAskTrainer: _openTrainerWithPrompt,
            )
          else
            const SizedBox.shrink(),
          if (_visitedTabs.contains(3))
            ProfileScreen(trackingService: widget.trackingService)
          else
            const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: FloatingPillNav(
        currentIndex: _currentIndex,
        onTap: _selectTab,
      ),
    );
  }
}
