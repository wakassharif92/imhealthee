// Mock data for the in-app Developer Gallery (see developer_gallery_view.dart).
//
// Every model here is hand-built in memory — nothing is read from or
// written to Supabase. Only reachable when Settings > Developer Gallery is
// toggled on, gated behind DeveloperGalleryService.

import 'dart:math';

import '../core/constants/app_constants.dart';
import '../data/models/account_profile_model.dart';
import '../data/models/analysis_model.dart';
import '../data/models/connection_model.dart';
import '../data/models/food_entry_model.dart';
import '../data/models/health_hub_models.dart';
import '../data/models/meal_plan_model.dart';
import '../data/models/nutrition_targets_model.dart';
import '../data/models/routine_plan_model.dart';
import '../data/models/emotion_check_in_model.dart';
import '../data/models/social_feed_item.dart';
import '../data/models/step_entry_model.dart';
import '../data/models/user_model.dart';
import '../modules/social/controllers/profile_dashboard_controller.dart';
import '../modules/social/controllers/social_controller.dart';
import '../core/utils/wellness_scoring.dart';

const _selfUserId = 'demo-user';
const _selfProfileId = 'demo-profile-self';
const _kidProfileId = 'demo-profile-kid';

DateTime _at(DateTime day, int hour, int minute) =>
    DateTime(day.year, day.month, day.day, hour, minute);

DateTime _daysAgo(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
}

// ---------------------------------------------------------------------------
// Food Log
// ---------------------------------------------------------------------------

class FoodLogFixture {
  const FoodLogFixture({
    required this.entries,
    required this.targets,
    required this.profile,
  });

  final List<FoodEntryModel> entries;
  final NutritionTargetsModel targets;
  final AccountProfileModel profile;
}

FoodEntryModel _meal({
  required DateTime day,
  required int hour,
  required int minute,
  required String text,
  required int cal,
  required int protein,
  required int carbs,
  required int fat,
}) {
  final createdAt = _at(day, hour, minute);
  return FoodEntryModel(
    id: 'food-${createdAt.millisecondsSinceEpoch}',
    userId: _selfUserId,
    profileId: _selfProfileId,
    createdAt: createdAt,
    visibility: AppConstants.visibilityPrivate,
    entryType: FoodEntryType.food,
    text: text,
    estimatedCaloriesKcal: cal,
    estimatedProteinGrams: protein,
    estimatedCarbsGrams: carbs,
    estimatedFatGrams: fat,
    nutritionSource: NutritionSource.atomAi,
    nutritionCalculatedAt: createdAt,
  );
}

FoodEntryModel _drink({
  required DateTime day,
  required int hour,
  required int minute,
  required String name,
  required int amountMl,
  List<String> tags = const ['hydration'],
  int cal = 0,
}) {
  final createdAt = _at(day, hour, minute);
  return FoodEntryModel(
    id: 'drink-${createdAt.millisecondsSinceEpoch}',
    userId: _selfUserId,
    profileId: _selfProfileId,
    createdAt: createdAt,
    visibility: AppConstants.visibilityPrivate,
    entryType: FoodEntryType.drink,
    drinkName: name,
    drinkAmountMl: amountMl,
    drinkTags: tags,
    estimatedCaloriesKcal: cal,
    estimatedProteinGrams: 0,
    estimatedCarbsGrams: cal > 0 ? (cal / 4).round() : 0,
    estimatedFatGrams: 0,
    nutritionSource: NutritionSource.atomAi,
    nutritionCalculatedAt: createdAt,
  );
}

FoodLogFixture buildFoodLogFixture() {
  final today = _daysAgo(0);
  final yesterday = _daysAgo(1);

  final entries = <FoodEntryModel>[
    _meal(
      day: today,
      hour: 8,
      minute: 10,
      text: 'Oatmeal with banana, chia seeds and a drizzle of honey',
      cal: 420,
      protein: 14,
      carbs: 68,
      fat: 9,
    ),
    _drink(day: today, hour: 9, minute: 0, name: 'Water', amountMl: 500),
    _meal(
      day: today,
      hour: 13,
      minute: 5,
      text: 'Grilled chicken breast with quinoa and roasted vegetables',
      cal: 560,
      protein: 48,
      carbs: 42,
      fat: 18,
    ),
    _drink(
      day: today,
      hour: 16,
      minute: 30,
      name: 'Green smoothie',
      amountMl: 350,
      tags: const ['smoothie'],
      cal: 180,
    ),
    _meal(
      day: today,
      hour: 19,
      minute: 45,
      text: 'Salmon fillet with steamed broccoli and brown rice',
      cal: 610,
      protein: 42,
      carbs: 45,
      fat: 24,
    ),
    _drink(day: today, hour: 21, minute: 0, name: 'Water', amountMl: 500),
    _meal(
      day: yesterday,
      hour: 7,
      minute: 50,
      text: 'Greek yogurt with mixed berries and granola',
      cal: 380,
      protein: 22,
      carbs: 52,
      fat: 10,
    ),
    _meal(
      day: yesterday,
      hour: 12,
      minute: 40,
      text: 'Turkey and avocado wholegrain wrap with side salad',
      cal: 520,
      protein: 34,
      carbs: 48,
      fat: 20,
    ),
    _drink(
      day: yesterday,
      hour: 15,
      minute: 15,
      name: 'Water',
      amountMl: 600,
    ),
    _meal(
      day: yesterday,
      hour: 20,
      minute: 0,
      text: 'Beef stir-fry with peppers, broccoli and jasmine rice',
      cal: 640,
      protein: 40,
      carbs: 58,
      fat: 22,
    ),
  ];

  const targets = NutritionTargetsModel(
    age: 32,
    caloriesKcal: 2200,
    proteinGrams: 140,
    carbsGrams: 230,
    fatGrams: 70,
    waterMl: 2600,
  );

  final profile = AccountProfileModel(
    id: _selfProfileId,
    name: AppConstants.currentUserName,
    relationship: 'Self',
    heightCm: 175,
    weightKg: 72,
    dateOfBirth: DateTime(1993, 5, 10),
    country: 'Pakistan',
    gender: 'male',
    nutritionGoal: NutritionGoal.healthyDiet,
    activityLevel: ActivityLevel.moderate,
    hasCompletedDetails: true,
  );

  return FoodLogFixture(entries: entries, targets: targets, profile: profile);
}

// ---------------------------------------------------------------------------
// Meal Plan
// ---------------------------------------------------------------------------

class MealPlanFixture {
  const MealPlanFixture({required this.plans, required this.itemLogs});

  final List<MealPlanModel> plans;
  final List<MealPlanItemLogModel> itemLogs;
}

MealPlanFixture buildMealPlanFixture() {
  final createdAt = _daysAgo(18);
  final items = <MealPlanItemModel>[
    const MealPlanItemModel(
      id: 'mp-item-breakfast',
      hour: 7,
      minute: 30,
      mealType: 'Breakfast',
      description: 'Oats with banana, milk and a spoon of peanut butter',
      days: [],
    ),
    const MealPlanItemModel(
      id: 'mp-item-lunch',
      hour: 13,
      minute: 0,
      mealType: 'Lunch',
      description: 'Grilled chicken, brown rice and roasted vegetables',
      days: [],
    ),
    const MealPlanItemModel(
      id: 'mp-item-snack',
      hour: 16,
      minute: 30,
      mealType: 'Snack',
      description: 'Greek yogurt with mixed berries',
      days: [],
    ),
    const MealPlanItemModel(
      id: 'mp-item-dinner',
      hour: 20,
      minute: 0,
      mealType: 'Dinner',
      description: 'Baked salmon, steamed broccoli and quinoa',
      days: [],
    ),
    const MealPlanItemModel(
      id: 'mp-item-postworkout',
      hour: 18,
      minute: 15,
      mealType: 'Post-workout',
      description: 'Protein shake with a banana',
      days: [1, 3, 5],
    ),
  ];

  final plan = MealPlanModel(
    id: 'mealplan-1',
    userId: _selfUserId,
    profileId: _selfProfileId,
    title: 'Family healthy eating plan',
    purpose: 'Healthy diet',
    source: 'custom',
    notes: 'No shellfish allergy in the house. Prefers home-cooked meals.',
    aiReview:
        'This plan is well balanced across the week with good protein and '
        'vegetable variety. Consider adding one more fibre-rich snack on '
        'training days to support recovery.',
    items: items,
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  final today = _daysAgo(0);
  final itemLogs = <MealPlanItemLogModel>[
    MealPlanItemLogModel(
      id: 'mp-log-1',
      userId: _selfUserId,
      profileId: _selfProfileId,
      planId: plan.id,
      itemId: 'mp-item-breakfast',
      logDate: today,
      status: 'followed',
      createdAt: _at(today, 8, 0),
      updatedAt: _at(today, 8, 0),
    ),
    MealPlanItemLogModel(
      id: 'mp-log-2',
      userId: _selfUserId,
      profileId: _selfProfileId,
      planId: plan.id,
      itemId: 'mp-item-lunch',
      logDate: today,
      status: 'followed',
      createdAt: _at(today, 13, 20),
      updatedAt: _at(today, 13, 20),
    ),
  ];

  return MealPlanFixture(plans: [plan], itemLogs: itemLogs);
}

// ---------------------------------------------------------------------------
// Routine Plan
// ---------------------------------------------------------------------------

class RoutinePlanFixture {
  const RoutinePlanFixture({required this.plans, required this.itemLogs});

  final List<RoutinePlanModel> plans;
  final List<RoutineItemLogModel> itemLogs;
}

RoutinePlanFixture buildRoutinePlanFixture() {
  final createdAt = _daysAgo(25);
  final items = <RoutinePlanItemModel>[
    const RoutinePlanItemModel(
      id: 'rp-item-wake',
      hour: 6,
      minute: 30,
      endHour: 6,
      endMinute: 45,
      activityType: 'Wake up',
      title: 'Wake up',
      notes: 'Glass of water first thing',
      reminderEnabled: true,
    ),
    const RoutinePlanItemModel(
      id: 'rp-item-exercise',
      hour: 6,
      minute: 45,
      endHour: 7,
      endMinute: 15,
      activityType: 'Exercise',
      title: 'Morning workout',
      notes: '30 min run or home strength routine',
      reminderEnabled: true,
    ),
    const RoutinePlanItemModel(
      id: 'rp-item-shower',
      hour: 7,
      minute: 15,
      endHour: 7,
      endMinute: 45,
      activityType: 'Morning routine',
      title: 'Shower and get ready',
      notes: '',
      reminderEnabled: false,
    ),
    const RoutinePlanItemModel(
      id: 'rp-item-work',
      hour: 9,
      minute: 0,
      endHour: 17,
      endMinute: 0,
      activityType: 'Work',
      title: 'Work block',
      notes: 'Office job, hybrid schedule',
      reminderEnabled: false,
    ),
    const RoutinePlanItemModel(
      id: 'rp-item-family',
      hour: 19,
      minute: 0,
      endHour: 19,
      endMinute: 45,
      activityType: 'Family',
      title: 'Family dinner',
      notes: 'No screens at the table',
      reminderEnabled: true,
    ),
    const RoutinePlanItemModel(
      id: 'rp-item-reading',
      hour: 21,
      minute: 30,
      endHour: 22,
      endMinute: 0,
      activityType: 'Reading',
      title: 'Wind down with a book',
      notes: '',
      reminderEnabled: true,
    ),
  ];

  final plan = RoutinePlanModel(
    id: 'routine-1',
    userId: _selfUserId,
    profileId: _selfProfileId,
    title: 'Weekday morning routine',
    mode: 'Normal routine',
    source: 'custom',
    context:
        'Life type: Office job\nWorking days: Mon, Tue, Wed, Thu, Fri\n'
        'Sleep/wake preference: wake 6:30 AM, sleep 10:30 PM\n'
        'Goal: More consistent mornings and better sleep',
    aiSuggestion:
        'Your routine is realistic and consistent. Keeping the workout right '
        'after waking up is a great habit for sticking with it long-term.',
    items: items,
    isActive: true,
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  final today = _daysAgo(0);
  final itemLogs = <RoutineItemLogModel>[
    RoutineItemLogModel(
      id: 'rp-log-1',
      userId: _selfUserId,
      profileId: _selfProfileId,
      planId: plan.id,
      itemId: 'rp-item-wake',
      logDate: today,
      status: 'done',
      createdAt: _at(today, 6, 32),
      updatedAt: _at(today, 6, 32),
    ),
    RoutineItemLogModel(
      id: 'rp-log-2',
      userId: _selfUserId,
      profileId: _selfProfileId,
      planId: plan.id,
      itemId: 'rp-item-exercise',
      logDate: today,
      status: 'done',
      createdAt: _at(today, 7, 10),
      updatedAt: _at(today, 7, 10),
    ),
    RoutineItemLogModel(
      id: 'rp-log-3',
      userId: _selfUserId,
      profileId: _selfProfileId,
      planId: plan.id,
      itemId: 'rp-item-shower',
      logDate: today,
      status: 'done',
      createdAt: _at(today, 7, 40),
      updatedAt: _at(today, 7, 40),
    ),
  ];

  return RoutinePlanFixture(plans: [plan], itemLogs: itemLogs);
}

// ---------------------------------------------------------------------------
// Health Hub
// ---------------------------------------------------------------------------

class HealthHubFixture {
  const HealthHubFixture({
    required this.medicines,
    required this.vitals,
    required this.appointments,
    required this.notes,
    required this.intakeLogs,
  });

  final List<MedicineReminderModel> medicines;
  final List<VitalReadingModel> vitals;
  final List<DoctorAppointmentModel> appointments;
  final List<HealthRecordNoteModel> notes;
  final List<MedicineIntakeLogModel> intakeLogs;
}

HealthHubFixture buildHealthHubFixture() {
  final today = _daysAgo(0);

  final vitaminD = MedicineReminderModel(
    id: 'med-vitd',
    userId: _selfUserId,
    profileId: _selfProfileId,
    name: 'Vitamin D3',
    form: 'Tablet',
    dose: '1000 IU',
    doses: const [
      MedicineDoseModel(id: 'vitd-morning', label: 'Morning', hour: 8, minute: 0),
    ],
    notes: 'Take with breakfast',
    createdAt: _daysAgo(40),
  );

  final metformin = MedicineReminderModel(
    id: 'med-metformin',
    userId: _selfUserId,
    profileId: _selfProfileId,
    name: 'Metformin',
    form: 'Tablet',
    dose: '500 mg',
    doses: const [
      MedicineDoseModel(id: 'met-morning', label: 'Morning', hour: 8, minute: 0),
      MedicineDoseModel(id: 'met-evening', label: 'Evening', hour: 20, minute: 0),
    ],
    notes: 'For blood sugar management',
    createdAt: _daysAgo(90),
  );

  final multivitamin = MedicineReminderModel(
    id: 'med-multivit',
    userId: _selfUserId,
    profileId: _selfProfileId,
    name: "Children's Multivitamin",
    form: 'Liquid',
    dose: '5 ml',
    doses: const [
      MedicineDoseModel(id: 'mv-morning', label: 'Morning', hour: 8, minute: 30),
    ],
    notes: 'For Ayaan, with breakfast',
    createdAt: _daysAgo(30),
  );

  final vitals = <VitalReadingModel>[
    VitalReadingModel(
      id: 'vital-bp',
      userId: _selfUserId,
      profileId: _selfProfileId,
      type: 'Blood pressure',
      value: '118/76',
      secondValue: '',
      notes: 'Resting, morning reading',
      loggedAt: _at(_daysAgo(1), 8, 5),
    ),
    VitalReadingModel(
      id: 'vital-weight',
      userId: _selfUserId,
      profileId: _selfProfileId,
      type: 'Weight',
      value: '72.4',
      secondValue: '',
      notes: '',
      loggedAt: _at(_daysAgo(2), 7, 45),
    ),
  ];

  final appointments = <DoctorAppointmentModel>[
    DoctorAppointmentModel(
      id: 'appt-1',
      userId: _selfUserId,
      profileId: _selfProfileId,
      doctorName: 'Dr. Ayesha Malik',
      reason: 'Annual physical checkup',
      notes: 'Bring recent lab reports',
      appointmentAt: _at(_daysAgo(-5), 11, 0),
      createdAt: _daysAgo(6),
    ),
  ];

  final notes = <HealthRecordNoteModel>[
    HealthRecordNoteModel(
      id: 'note-1',
      userId: _selfUserId,
      profileId: _selfProfileId,
      type: 'Lab report',
      title: 'Blood work - August',
      body: 'Cholesterol and glucose levels within normal range.',
      createdAt: _daysAgo(10),
    ),
  ];

  final intakeLogs = <MedicineIntakeLogModel>[
    MedicineIntakeLogModel(
      id: 'intake-1',
      userId: _selfUserId,
      profileId: _selfProfileId,
      medicineId: 'med-vitd',
      doseId: 'vitd-morning',
      logDate: today,
      status: 'taken',
      takenAt: _at(today, 8, 5),
      createdAt: _at(today, 8, 5),
      updatedAt: _at(today, 8, 5),
    ),
    MedicineIntakeLogModel(
      id: 'intake-2',
      userId: _selfUserId,
      profileId: _selfProfileId,
      medicineId: 'med-metformin',
      doseId: 'met-morning',
      logDate: today,
      status: 'taken',
      takenAt: _at(today, 8, 10),
      createdAt: _at(today, 8, 10),
      updatedAt: _at(today, 8, 10),
    ),
  ];

  return HealthHubFixture(
    medicines: [vitaminD, metformin, multivitamin],
    vitals: vitals,
    appointments: appointments,
    notes: notes,
    intakeLogs: intakeLogs,
  );
}

// ---------------------------------------------------------------------------
// Steps
// ---------------------------------------------------------------------------

class StepsFixture {
  const StepsFixture({
    required this.history,
    required this.todaySteps,
    required this.distanceKm,
    required this.activeMinutes,
    required this.caloriesBurned,
  });

  final List<StepEntryModel> history;
  final int todaySteps;
  final double distanceKm;
  final int activeMinutes;
  final int caloriesBurned;
}

StepsFixture buildStepsFixture() {
  final random = Random(42);
  final history = <StepEntryModel>[];
  const totalDays = 56;

  for (var i = totalDays - 1; i >= 0; i--) {
    final day = _daysAgo(i);
    final weekIndex = i ~/ 7; // 0 = this week, higher = further back
    final weeklyBase = (9600 - weekIndex * 420).clamp(5000, 9600);
    final wiggle = random.nextInt(1400) - 700;
    var steps = (weeklyBase + wiggle).clamp(3200, 12200);
    if (i == 0) {
      // Today trends nicely above its own weekly average.
      steps = 10650;
    }
    history.add(
      StepEntryModel(
        id: 'step-$i',
        userId: _selfUserId,
        profileId: _selfProfileId,
        date: day,
        steps: steps,
        distanceKm: double.parse((steps * 0.00075).toStringAsFixed(2)),
        activeMinutes: (steps / 155).round(),
        caloriesBurned: (steps * 0.041).round(),
      ),
    );
  }

  final today = history.last;
  return StepsFixture(
    history: history,
    todaySteps: today.steps,
    distanceKm: today.distanceKm,
    activeMinutes: today.activeMinutes,
    caloriesBurned: today.caloriesBurned,
  );
}

// ---------------------------------------------------------------------------
// Emotions Hub
// ---------------------------------------------------------------------------

List<EmotionCheckInModel> buildEmotionsFixture() {
  return [
    EmotionCheckInModel(
      id: 'emo-1',
      userId: _selfUserId,
      profileId: _selfProfileId,
      emotion: 'Grateful',
      intensity: 8,
      reason: 'Had a really good family dinner tonight',
      aiAdvice:
          "That's wonderful to hear. Moments like these are worth savoring — "
          'try writing down one thing from tonight you want to remember. '
          'Sharing meals together is one of the simplest ways to stay '
          'connected as a family.',
      createdAt: _at(_daysAgo(0), 20, 30),
    ),
    EmotionCheckInModel(
      id: 'emo-2',
      userId: _selfUserId,
      profileId: _selfProfileId,
      emotion: 'Stressed',
      intensity: 6,
      reason: 'Big deadline at work this week',
      aiAdvice:
          "It's completely understandable to feel stretched with a big "
          'deadline coming up. Try breaking the work into smaller blocks '
          'with short breaks in between, and protect at least 20 minutes '
          'today for something that helps you reset — a walk, music, or '
          'just quiet time.',
      createdAt: _at(_daysAgo(1), 17, 15),
    ),
    EmotionCheckInModel(
      id: 'emo-3',
      userId: _selfUserId,
      profileId: _selfProfileId,
      emotion: 'Happy',
      intensity: 9,
      reason: 'Finished a 5k run this morning',
      aiAdvice:
          'Great job following through this morning! Physical activity is '
          'one of the most reliable mood boosters, and finishing a goal '
          'like this builds real momentum. Keep noticing how good this '
          'feeling is — it makes the next run easier to start.',
      createdAt: _at(_daysAgo(2), 7, 0),
    ),
  ];
}

// ---------------------------------------------------------------------------
// Social / Family circle
// ---------------------------------------------------------------------------

class SocialFixture {
  const SocialFixture({
    required this.currentUser,
    required this.connections,
    required this.sharedFeed,
    required this.rankItems,
    required this.profiles,
    required this.profileSummaries,
  });

  final UserModel currentUser;
  final List<ConnectionModel> connections;
  final List<SocialFeedItem> sharedFeed;
  final List<SocialRankItem> rankItems;
  final List<AccountProfileModel> profiles;
  final List<ProfileSummary> profileSummaries;
}

SocialFixture buildSocialFixture() {
  final selfProfile = AccountProfileModel(
    id: _selfProfileId,
    name: AppConstants.currentUserName,
    relationship: 'Self',
    heightCm: 175,
    weightKg: 72,
    dateOfBirth: DateTime(1993, 5, 10),
    country: 'Pakistan',
    gender: 'male',
    hasCompletedDetails: true,
  );
  final kidProfile = AccountProfileModel(
    id: _kidProfileId,
    name: 'Ayaan',
    relationship: 'Child',
    heightCm: 128,
    weightKg: 27,
    dateOfBirth: DateTime(2016, 3, 2),
    country: 'Pakistan',
    gender: 'male',
    hasCompletedDetails: true,
  );

  final currentUser = UserModel(
    id: _selfUserId,
    name: AppConstants.currentUserName,
    email: 'wakas@example.com',
    isPublic: true,
    profiles: [selfProfile, kidProfile],
  );

  final connections = <ConnectionModel>[
    ConnectionModel(
      id: 'conn-1',
      senderEmail: 'wakas@example.com',
      senderName: AppConstants.currentUserName,
      recipientEmail: 'amina@example.com',
      recipientName: 'Amina Khan',
      status: 'accepted',
      createdAt: _daysAgo(20),
    ),
    ConnectionModel(
      id: 'conn-2',
      senderEmail: 'bilal@example.com',
      senderName: 'Bilal Ahmed',
      recipientEmail: 'wakas@example.com',
      recipientName: AppConstants.currentUserName,
      status: 'accepted',
      createdAt: _daysAgo(15),
    ),
  ];

  final sharedFeed = <SocialFeedItem>[
    SocialFeedItem(
      userId: 'user-2',
      userName: 'Amina Khan',
      userEmail: 'amina@example.com',
      profileName: 'Amina Khan',
      entry: FoodEntryModel(
        id: 'feed-1',
        userId: 'user-2',
        profileId: 'user-2-self',
        createdAt: _at(_daysAgo(0), 13, 10),
        visibility: AppConstants.visibilityShared,
        text: 'Grilled salmon salad with lemon vinaigrette',
        estimatedCaloriesKcal: 480,
        estimatedProteinGrams: 36,
        estimatedCarbsGrams: 22,
        estimatedFatGrams: 24,
        nutritionSource: NutritionSource.atomAi,
        nutritionCalculatedAt: _at(_daysAgo(0), 13, 10),
      ),
    ),
    SocialFeedItem(
      userId: 'user-3',
      userName: 'Bilal Ahmed',
      userEmail: 'bilal@example.com',
      profileName: 'Bilal Ahmed',
      entry: FoodEntryModel(
        id: 'feed-2',
        userId: 'user-3',
        profileId: 'user-3-self',
        createdAt: _at(_daysAgo(0), 7, 20),
        visibility: AppConstants.visibilityShared,
        entryType: FoodEntryType.drink,
        drinkName: 'Post-workout protein smoothie',
        drinkAmountMl: 400,
        drinkTags: const ['smoothie'],
        estimatedCaloriesKcal: 260,
        estimatedProteinGrams: 28,
        estimatedCarbsGrams: 24,
        estimatedFatGrams: 6,
        nutritionSource: NutritionSource.atomAi,
        nutritionCalculatedAt: _at(_daysAgo(0), 7, 20),
      ),
    ),
    SocialFeedItem(
      userId: 'user-2',
      userName: 'Amina Khan',
      userEmail: 'amina@example.com',
      profileName: 'Amina Khan',
      entry: FoodEntryModel(
        id: 'feed-3',
        userId: 'user-2',
        profileId: 'user-2-self',
        createdAt: _at(_daysAgo(1), 19, 30),
        visibility: AppConstants.visibilityShared,
        text: 'Homemade vegetable soup with wholegrain bread',
        estimatedCaloriesKcal: 340,
        estimatedProteinGrams: 14,
        estimatedCarbsGrams: 46,
        estimatedFatGrams: 10,
        nutritionSource: NutritionSource.atomAi,
        nutritionCalculatedAt: _at(_daysAgo(1), 19, 30),
      ),
    ),
  ];

  final rankItems = <SocialRankItem>[
    const SocialRankItem(
      profileId: _selfProfileId,
      isSelf: true,
      displayName: AppConstants.currentUserName,
      contextLabel: 'You',
      scoreLabel: '68,420 steps this week',
      insight: 'Strong activity level this week.',
    ),
    const SocialRankItem(
      profileId: 'user-2-self',
      isSelf: false,
      displayName: 'Amina Khan',
      contextLabel: 'Amina Khan',
      scoreLabel: '61,150 steps this week',
      insight: 'Strong activity level this week.',
    ),
    const SocialRankItem(
      profileId: 'user-3-self',
      isSelf: false,
      displayName: 'Bilal Ahmed',
      contextLabel: 'Bilal Ahmed',
      scoreLabel: '47,980 steps this week',
      insight: 'Moderate activity level this week.',
    ),
  ];

  final profileSummaries = <ProfileSummary>[
    ProfileSummary(
      profile: selfProfile,
      weeklySteps: 68420,
      weeklyWaterMl: 15400,
      healthyNutritionDays: 5,
      mealPlan: const PlanAdherence(total: 20, matched: 16),
      routinePlan: const PlanAdherence(total: 18, matched: 14),
      compositeScore: 88.5,
    ),
    ProfileSummary(
      profile: kidProfile,
      weeklySteps: 41200,
      weeklyWaterMl: 9800,
      healthyNutritionDays: 4,
      mealPlan: const PlanAdherence(total: 20, matched: 13),
      routinePlan: const PlanAdherence(total: 14, matched: 10),
      compositeScore: 74.1,
    ),
  ];

  return SocialFixture(
    currentUser: currentUser,
    connections: connections,
    sharedFeed: sharedFeed,
    rankItems: rankItems,
    profiles: [selfProfile, kidProfile],
    profileSummaries: profileSummaries,
  );
}

// ---------------------------------------------------------------------------
// AI Insights
// ---------------------------------------------------------------------------

AnalysisModel buildAiInsightFixture() {
  final now = DateTime.now();
  return AnalysisModel(
    id: 'analysis-1',
    userId: _selfUserId,
    profileId: _selfProfileId,
    type: AppConstants.analysisDaily,
    sourceType: 'daily_summary',
    title: "Today's insight",
    contextSummary:
        '3 meals - 2 drinks logged. Oatmeal with banana for breakfast, '
        'grilled chicken and quinoa bowl for lunch, salmon with broccoli '
        'and brown rice for dinner.',
    result:
        'Overall a strong, balanced day. Your meals covered a good mix of '
        'lean protein, whole grains and vegetables, and you stayed close '
        'to your calorie and protein targets. Hydration was on track with '
        'two logged glasses of water plus a smoothie in the afternoon. '
        'Keep this rhythm going into tomorrow.',
    createdAt: now,
    details: const AIInsightDetails(
      healthLabel: 'Balanced',
      healthyOrNotReason:
          'Meals were well balanced across protein, carbs and healthy '
          'fats, with good vegetable variety across the day.',
      suggestion:
          '- Add one more glass of water before bed.\n'
          '- Keep portion sizes consistent tomorrow.\n'
          '- Consider a lighter, earlier dinner on workout days.',
      estimatedCalories: '1690 kcal',
      estimatedProtein: '104 g',
      estimatedCarbs: '155 g',
      estimatedFat: '51 g',
      atomAiSays:
          'Great consistency today. Your protein intake supports recovery '
          'and your meals stayed within a healthy calorie range for your '
          'goals. Keep up the balanced approach.',
    ),
  );
}
