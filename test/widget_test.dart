import 'package:fitring_ai/main.dart';
import 'package:fitring_ai/models/daily_activity.dart';
import 'package:fitring_ai/models/user_profile.dart';
import 'package:fitring_ai/screens/summary_screen.dart';
import 'package:fitring_ai/services/activity_tracking_service.dart';
import 'package:fitring_ai/services/exercise_repository.dart';
import 'package:fitring_ai/services/storage_service.dart';
import 'package:fitring_ai/services/trainer_llm_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('UserProfile and DailyActivity round-trip serialization', () {
    final profile = UserProfile.defaults().copyWith(
      name: 'Rishi',
      dailyCalorieGoal: 600,
      onboardingComplete: true,
    );
    final decodedProfile = UserProfile.fromJson(profile.toJson());
    expect(decodedProfile.name, 'Rishi');
    expect(decodedProfile.dailyCalorieGoal, 600);
    expect(decodedProfile.onboardingComplete, isTrue);

    final activity = DailyActivity.empty('2026-11-27', restingBmr: 1650).copyWith(
      activeCalories: 300,
      steps: 5200,
    );
    expect(activity.progressFor(600), closeTo(0.5, 0.001));
    final decodedActivity = DailyActivity.fromJson(activity.toJson());
    expect(decodedActivity.steps, 5200);
    expect(decodedActivity.hourlyCalories.length, 24);
  });

  testWidgets('Onboarding -> Summary -> Simulator -> Navigation smoke test', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    final tracking = ActivityTrackingService(storage);
    final exerciseRepo = ExerciseRepository(useIsolate: false);
    await tester.runAsync(() => exerciseRepo.load());

    await tester.pumpWidget(
      FitRingApp(
        storageService: storage,
        trackingService: tracking,
        exerciseRepository: exerciseRepo,
        llmService: GeminiTrainerService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FitRing AI'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Start Closing Rings'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Start Closing Rings'), findsOneWidget);
    await tester.tap(find.text('Start Closing Rings'));
    await tester.pumpAndSettle();

    expect(find.text('Move'), findsOneWidget);

    final summaryScrollable = find.descendant(
      of: find.byType(SummaryScreen),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Steps'),
      200,
      scrollable: summaryScrollable,
    );
    expect(find.text('Steps'), findsOneWidget);
    expect(find.text('Distance'), findsOneWidget);
    expect(find.text('Flights Climbed'), findsOneWidget);

    // Test Simulator +500 Steps button updates steps.
    final beforeSteps = tracking.selectedActivity.steps;
    await tester.scrollUntilVisible(
      find.text('+500 Steps'),
      200,
      scrollable: summaryScrollable,
    );
    await tester.tap(find.text('+500 Steps'));
    await tester.pumpAndSettle();
    expect(tracking.selectedActivity.steps, beforeSteps + 500);

    // Switch to Gym Exercises tab.
    await tester.tap(find.text('Exercises'));
    await tester.pumpAndSettle();
    expect(find.text('Gym Exercises'), findsOneWidget);
    expect(exerciseRepo.exercises.length, greaterThan(500));

    // Switch to AI Trainer tab and test offline coach reply.
    await tester.tap(find.text('AI Trainer'));
    await tester.pumpAndSettle();
    expect(find.text('AI Personal Trainer'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).last,
      'Give me a chest workout',
    );
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('Offline Mode'), findsOneWidget);

    // Switch to Profile tab.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
  });
}
