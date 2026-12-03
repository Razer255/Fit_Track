import 'package:fitring_ai/main.dart';
import 'package:fitring_ai/models/daily_activity.dart';
import 'package:fitring_ai/models/user_profile.dart';
import 'package:fitring_ai/screens/summary_screen.dart';
import 'package:fitring_ai/services/activity_tracking_service.dart';
import 'package:fitring_ai/services/exercise_repository.dart';
import 'package:fitring_ai/services/storage_service.dart';
import 'package:fitring_ai/services/trainer_llm_service.dart';
import 'package:fitring_ai/widgets/ring_center_emblem.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Auto-calculated KCAL target & 80% Green/Red ring threshold', () {
    final fatLossProfile = UserProfile.defaults().copyWith(
      name: 'Rishi',
      sex: BiologicalSex.male,
      age: 25,
      heightCm: 178,
      weightKg: 78,
      goal: FitnessGoal.fatLoss,
      onboardingComplete: true,
    );
    final muscleGainProfile = fatLossProfile.copyWith(
      goal: FitnessGoal.muscleGain,
    );

    expect(
      fatLossProfile.dailyCalorieGoal,
      lessThan(muscleGainProfile.dailyCalorieGoal),
    );
    expect(fatLossProfile.dailyCalorieGoal, greaterThan(1400));

    final decodedProfile = UserProfile.fromJson(fatLossProfile.toJson());
    expect(decodedProfile.name, 'Rishi');
    expect(decodedProfile.dailyCalorieGoal, fatLossProfile.dailyCalorieGoal);

    final target = fatLossProfile.dailyCalorieGoal;
    final below80 = DailyActivity.empty('2026-11-28').copyWith(
      intakeCalories: (target * 0.75).round(),
    );
    final at80 = below80.copyWith(
      intakeCalories: (target * 0.80).ceil(),
    );
    expect(below80.isGreenFor(target), isFalse);
    expect(at80.isGreenFor(target), isTrue);
  });

  testWidgets('Onboarding -> Summary 80% Ring Flip -> Tabs smoke test', (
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

    await tester.scrollUntilVisible(
      find.text('GOAL KCAL / DAY'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('GOAL KCAL / DAY'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Launch .CoreArc'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Launch .CoreArc'));
    await tester.pumpAndSettle();

    expect(find.text('Daily Kcal Intake'), findsOneWidget);
    // Today seeds around 64% (Red); adding +500 KCAL crosses 80% and flips Green.
    expect(
      tracking.selectedActivity.isGreenFor(tracking.profile.dailyCalorieGoal),
      isFalse,
    );
    expect(find.textContaining('Red (<80%)'), findsNothing);

    final summaryScrollable = find
        .descendant(
          of: find.byType(SummaryScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    // Scroll down so +500 KCAL sits comfortably above the FloatingPillNav.
    await tester.drag(summaryScrollable, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+500 KCAL'));
    await tester.pumpAndSettle();
    expect(
      tracking.selectedActivity.isGreenFor(tracking.profile.dailyCalorieGoal),
      isTrue,
    );
    expect(find.textContaining('Green Zone'), findsWidgets);

    // Scroll back up to bring the ring PageView into view, then switch to STEPS.
    await tester.scrollUntilVisible(
      find.byType(PageView),
      -200,
      scrollable: summaryScrollable,
    );
    await tester.tap(find.text('STEPS'));
    await tester.pumpAndSettle();
    expect(find.text('Steps Meter'), findsOneWidget);
    expect(find.byType(RingCenterEmblem), findsNothing);

    // Swipe/tap back to KCAL Ring.
    await tester.tap(find.text('KCAL'));
    await tester.pumpAndSettle();
    expect(find.text('Daily Kcal Intake'), findsOneWidget);
    expect(find.byType(RingCenterEmblem), findsOneWidget);

    // Test Simulator +500 Steps button updates steps.
    final beforeSteps = tracking.selectedActivity.steps;
    await tester.scrollUntilVisible(
      find.text('Reset Day'),
      200,
      scrollable: summaryScrollable,
    );
    await tester.drag(summaryScrollable, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+500 Steps'));
    await tester.pumpAndSettle();
    expect(tracking.selectedActivity.steps, beforeSteps + 500);

    // Switch to Gym Exercises tab.
    await tester.tap(find.text('Exercises'));
    await tester.pumpAndSettle();
    expect(find.text('Gym Exercises'), findsOneWidget);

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
    expect(find.textContaining('9/10 free left today'), findsOneWidget);

    // Switch to Profile tab and ensure no API key input is exposed to users.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
    expect(find.text('Gemini API Key'), findsNothing);
  });
}
