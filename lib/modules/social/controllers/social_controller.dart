import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/developer_gallery_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/utils/wellness_scoring.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/connection_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/nutrition_totals_model.dart';
import '../../../data/models/sharing_preferences_model.dart';
import '../../../data/models/social_feed_item.dart';
import '../../../data/models/step_entry_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/meal_plan_repository.dart';
import '../../../data/repositories/routine_plan_repository.dart';
import '../../../data/repositories/social_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../steps/utils/steps_analytics.dart';

/// One ranked profile — either one of the current account's own profiles,
/// or a profile belonging to a connected account.
class SocialProfileRef {
  const SocialProfileRef({
    required this.accountId,
    required this.accountName,
    required this.profile,
    required this.isSelf,
  });

  final String accountId;
  final String accountName;
  final AccountProfileModel profile;
  final bool isSelf;
}

class SocialStepsSnapshot {
  const SocialStepsSnapshot({
    required this.todaySteps,
    required this.caloriesBurned,
    required this.history,
    required this.groups,
  });

  final int todaySteps;
  final int caloriesBurned;
  final List<StepEntryModel> history;
  final List<SocialProfileStepsGroup> groups;
}

class SocialProfileStepsGroup {
  const SocialProfileStepsGroup({
    required this.profileId,
    required this.profileName,
    required this.todaySteps,
    required this.caloriesBurned,
    required this.history,
  });

  final String profileId;
  final String profileName;
  final int todaySteps;
  final int caloriesBurned;
  final List<StepEntryModel> history;
}

class SocialRankItem {
  const SocialRankItem({
    required this.profileId,
    required this.isSelf,
    required this.displayName,
    required this.contextLabel,
    required this.scoreLabel,
    required this.insight,
  });

  final String profileId;
  final bool isSelf;
  final String displayName;
  final String contextLabel;
  final String scoreLabel;
  final String insight;
}

class SocialController extends GetxController {
  final _repository = Get.find<SocialRepository>();
  final _userRepository = Get.find<UserRepository>();
  final _mealPlanRepository = Get.find<MealPlanRepository>();
  final _routinePlanRepository = Get.find<RoutinePlanRepository>();
  final _session = Get.find<SessionService>();
  final _developerGallery = Get.find<DeveloperGalleryService>();

  final emailController = TextEditingController();
  final currentUser = Rxn<UserModel>();
  final connections = <ConnectionModel>[].obs;
  final sharedFeed = <SocialFeedItem>[].obs;
  final searchResults = <UserModel>[].obs;
  final isLoading = false.obs;
  final isSearching = false.obs;
  final isSendingInvitation = false.obs;
  final isLoadingHistory = false.obs;
  final isLoadingRank = false.obs;
  final pendingConnectionActionId = RxnString();
  final selectedPeopleTab = 'received'.obs;
  final selectedRankMetric = 'steps'.obs;
  final rankItems = <SocialRankItem>[].obs;

  static const rankMetrics = ['steps', 'water', 'nutrition', 'mealPlan', 'routine'];

  final Map<String, UserModel> _directoryUsersByEmail = <String, UserModel>{};
  final Map<String, Set<String>> _sharedCategoriesByEmail =
      <String, Set<String>>{};
  final isSavingSharingPreferences = false.obs;
  final Map<String, List<SocialRankItem>> _rankCache =
      <String, List<SocialRankItem>>{};

  String rankMetricLabel(String metric) {
    switch (metric) {
      case 'water':
        return 'Water';
      case 'nutrition':
        return 'Healthy eating';
      case 'mealPlan':
        return 'Meal plan';
      case 'routine':
        return 'Routine';
      case 'steps':
      default:
        return 'Steps';
    }
  }

  /// Meal-plan/routine-plan data is protected by row-level security to the
  /// owning account, so those two metrics can only rank the current
  /// account's own profiles — not connections'.
  bool isRankMetricSelfOnly(String metric) =>
      metric == 'mealPlan' || metric == 'routine';

  String get currentEmail =>
      currentUser.value?.email.trim().toLowerCase() ?? '';

  String get currentName => currentUser.value?.name.trim() ?? '';

  List<ConnectionModel> get invitedConnections => connections
      .where((connection) => connection.isInvitedBy(currentEmail))
      .toList();

  List<ConnectionModel> get receivedConnections => connections
      .where((connection) => connection.isPendingFor(currentEmail))
      .toList();

  List<ConnectionModel> get connectedConnections => connections
      .where((connection) => connection.isConnectedFor(currentEmail))
      .toList();

  List<ConnectionModel> get visiblePeopleConnections {
    switch (selectedPeopleTab.value) {
      case 'invited':
        return invitedConnections;
      case 'connected':
        return connectedConnections;
      case 'received':
      default:
        return receivedConnections;
    }
  }

  @override
  void onInit() {
    super.onInit();
    loadSocial();
  }

  Future<void> loadSocial() async {
    if (_developerGallery.isPreviewing.value) return;
    isLoading.value = true;
    try {
      final user = await _userRepository.getCurrentUser(_session.userId.value);
      currentUser.value = user;
      await _repository.upsertAppUser(user);
      await _reloadLists();
      await _restoreOrLoadRankings();
    } catch (error) {
      Get.snackbar('Social', '$error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> searchUsers(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) {
      searchResults.clear();
      return;
    }

    if (currentEmail.isEmpty) {
      return;
    }

    isSearching.value = true;
    try {
      final users = await _repository.searchUsersByEmail(
        query: normalized,
        currentEmail: currentEmail,
      );
      searchResults.assignAll(users);
    } catch (error) {
      Get.snackbar('Search', '$error');
    } finally {
      isSearching.value = false;
    }
  }

  Future<void> sendInvitation(UserModel user) async {
    if (currentEmail.isEmpty || currentName.isEmpty) {
      return;
    }

    isSendingInvitation.value = true;
    try {
      await _repository.sendInvitation(
        senderEmail: currentEmail,
        senderName: currentName,
        recipientEmail: user.email,
        recipientName: user.name,
      );
      emailController.clear();
      searchResults.clear();
      await _reloadLists();
      Get.snackbar('Invitation sent', 'Invite sent to ${user.email}');
    } catch (error) {
      Get.snackbar('Invitation', '$error');
    } finally {
      isSendingInvitation.value = false;
    }
  }

  Future<void> acceptInvitation(ConnectionModel connection) async {
    pendingConnectionActionId.value = connection.id;
    try {
      await _repository.acceptInvitation(connection.id);
      await _reloadLists();
      Get.snackbar(
        'Connection accepted',
        'You are now connected with ${connection.otherNameFor(currentEmail)}',
      );
    } catch (error) {
      Get.snackbar('Connection', '$error');
    } finally {
      pendingConnectionActionId.value = null;
    }
  }

  Future<List<FoodEntryModel>> loadHistoryForConnection(
    ConnectionModel connection,
  ) async {
    final directoryUser = directoryUserForConnection(connection);
    if (directoryUser == null) {
      throw Exception('This connected user is not available in the directory.');
    }

    isLoadingHistory.value = true;
    try {
      final entries = await _repository.getFoodHistory(directoryUser.id);
      final categories = sharedCategoriesFor(connection);
      return entries
          .where(
            (entry) => entry.isDrink
                ? categories.contains(SharingCategories.water)
                : categories.contains(SharingCategories.meals),
          )
          .toList();
    } finally {
      isLoadingHistory.value = false;
    }
  }

  Future<SocialStepsSnapshot> loadStepsForConnection(
    ConnectionModel connection,
  ) async {
    final directoryUser = directoryUserForConnection(connection);
    if (directoryUser == null) {
      throw Exception('This connected user is not available in the directory.');
    }

    final categories = sharedCategoriesFor(connection);
    final history = categories.contains(SharingCategories.steps)
        ? await _repository.getStepHistory(directoryUser.id)
        : <StepEntryModel>[];
    if (history.isEmpty) {
      return const SocialStepsSnapshot(
        todaySteps: 0,
        caloriesBurned: 0,
        history: <StepEntryModel>[],
        groups: <SocialProfileStepsGroup>[],
      );
    }

    history.sort((a, b) => b.date.compareTo(a.date));
    final grouped = <String, List<StepEntryModel>>{};
    for (final entry in history) {
      grouped.putIfAbsent(entry.profileId, () => <StepEntryModel>[]).add(entry);
    }

    final groups = grouped.entries.map((item) {
      final profileHistory = item.value.toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      final latest = profileHistory.first;
      return SocialProfileStepsGroup(
        profileId: item.key,
        profileName: profileNameForConnection(connection, item.key),
        todaySteps: latest.steps,
        caloriesBurned: latest.caloriesBurned,
        history: profileHistory,
      );
    }).toList()
      ..sort((a, b) => a.profileName.compareTo(b.profileName));

    final totalTodaySteps = groups.fold<int>(
      0,
      (sum, group) => sum + group.todaySteps,
    );
    final totalCalories = groups.fold<int>(
      0,
      (sum, group) => sum + group.caloriesBurned,
    );

    return SocialStepsSnapshot(
      todaySteps: totalTodaySteps,
      caloriesBurned: totalCalories,
      history: history,
      groups: groups,
    );
  }

  List<StepChartPoint> chartPointsFor({
    required List<StepEntryModel> history,
    required StepsRange range,
  }) {
    return StepsAnalytics.buildChartPoints(history: history, range: range);
  }

  UserModel? directoryUserForConnection(ConnectionModel connection) {
    return _directoryUsersByEmail[
      connection.otherEmailFor(currentEmail).trim().toLowerCase()
    ];
  }

  String displayNameForConnection(ConnectionModel connection) {
    final directoryUser = directoryUserForConnection(connection);
    return directoryUser?.name ?? connection.otherNameFor(currentEmail);
  }

  String displayEmailForConnection(ConnectionModel connection) {
    final directoryUser = directoryUserForConnection(connection);
    return directoryUser?.email ?? connection.otherEmailFor(currentEmail);
  }

  String profileNameForConnection(
    ConnectionModel connection,
    String profileId,
  ) {
    final directoryUser = directoryUserForConnection(connection);
    if (directoryUser == null) {
      return 'Profile';
    }

    final profile = directoryUser.profiles.cast<AccountProfileModel?>().firstWhere(
          (item) => item?.id == profileId,
          orElse: () => null,
        );
    if (profile == null) {
      return 'Profile';
    }
    return profile.name;
  }

  Future<void> _reloadLists() async {
    final loadedConnections = await _repository.getConnections(currentEmail);
    connections.assignAll(loadedConnections);
    await _loadDirectoryUsers(loadedConnections);
    final sharedCategories = await _repository.getSharedCategoriesForViewer(
      viewerEmail: currentEmail,
      connections: loadedConnections,
    );
    _sharedCategoriesByEmail
      ..clear()
      ..addAll(sharedCategories);
    final feedItems = await _repository.getSharedFeed(currentEmail);
    sharedFeed.assignAll(feedItems);
  }

  /// What the other side of [connection] has chosen to share with the
  /// current user. Defaults to [SharingCategories.defaults] (meals only)
  /// until they've opened their own sharing settings.
  Set<String> sharedCategoriesFor(ConnectionModel connection) {
    final email = connection.otherEmailFor(currentEmail).trim().toLowerCase();
    return _sharedCategoriesByEmail[email] ?? SharingCategories.defaults;
  }

  String? _emailForAccountId(String accountId) {
    for (final entry in _directoryUsersByEmail.entries) {
      if (entry.value.id == accountId) {
        return entry.key;
      }
    }
    return null;
  }

  /// Categories visible for [accountId] in the leaderboard pool — the
  /// current user's own account is never gated (it's their own data); a
  /// connected account is gated by what they've chosen to share.
  Set<String> _categoriesForAccount(String accountId) {
    if (accountId == currentUser.value?.id) {
      return SharingCategories.all.toSet();
    }
    final email = _emailForAccountId(accountId);
    if (email == null) {
      return SharingCategories.defaults;
    }
    return _sharedCategoriesByEmail[email] ?? SharingCategories.defaults;
  }

  /// What the current user has chosen to share with the other side of
  /// [connection] — used to pre-fill the sharing-settings sheet.
  Future<Set<String>> loadMySharingPreferences(
    ConnectionModel connection,
  ) async {
    final prefs = await _repository.getSharingPreferences(
      connectionId: connection.id,
      ownerEmail: currentEmail,
    );
    return prefs.categories;
  }

  Future<void> saveSharingPreferences({
    required ConnectionModel connection,
    required Set<String> categories,
  }) async {
    isSavingSharingPreferences.value = true;
    try {
      await _repository.setSharingPreferences(
        connectionId: connection.id,
        ownerEmail: currentEmail,
        categories: categories,
      );
      Get.snackbar(
        'Sharing settings',
        'Updated what you share with ${displayNameForConnection(connection)}.',
      );
    } catch (error) {
      Get.snackbar('Sharing settings', '$error');
    } finally {
      isSavingSharingPreferences.value = false;
    }
  }

  /// Rank position (1-based) and item for one of the current account's own
  /// profiles, for a given metric. Reuses the same scoring pipeline as the
  /// Rank tab, but never touches [rankItems]/[selectedRankMetric]/the cache
  /// so it can be queried from the "Your Profiles" detail view independently
  /// of whatever the Rank tab is currently showing.
  Future<MapEntry<int, SocialRankItem>?> rankPositionForProfile({
    required String metric,
    required String profileId,
  }) async {
    if (_developerGallery.isPreviewing.value) {
      final index = rankItems.indexWhere(
        (item) => item.isSelf && item.profileId == profileId,
      );
      if (index == -1) return null;
      return MapEntry(index + 1, rankItems[index]);
    }
    final items = await _buildRankings(metric);
    final index = items.indexWhere(
      (item) => item.isSelf && item.profileId == profileId,
    );
    if (index == -1) {
      return null;
    }
    return MapEntry(index + 1, items[index]);
  }

  Future<void> loadRankings() async {
    if (_developerGallery.isPreviewing.value) return;
    isLoadingRank.value = true;
    try {
      final metric = selectedRankMetric.value;
      final items = await _buildRankings(metric);
      rankItems.assignAll(items);
      _rankCache[metric] = List<SocialRankItem>.from(items);
    } catch (error) {
      Get.snackbar('Rank', '$error');
    } finally {
      isLoadingRank.value = false;
    }
  }

  void setRankMetric(String metric) {
    if (selectedRankMetric.value == metric) {
      return;
    }
    selectedRankMetric.value = metric;
    _restoreOrLoadRankings();
  }

  Future<void> _restoreOrLoadRankings() async {
    final cached = _rankCache[selectedRankMetric.value];
    if (cached != null) {
      rankItems.assignAll(cached);
      return;
    }
    await loadRankings();
  }

  /// Every profile that can appear in the leaderboard: the current
  /// account's own profiles, plus each accepted connection's profiles.
  List<SocialProfileRef> _rankPool({required bool selfOnly}) {
    final pool = <SocialProfileRef>[];
    final me = currentUser.value;
    if (me != null) {
      for (final profile in me.profiles) {
        pool.add(
          SocialProfileRef(
            accountId: me.id,
            accountName: me.name,
            profile: profile,
            isSelf: true,
          ),
        );
      }
    }

    if (!selfOnly) {
      for (final connection in connectedConnections) {
        final directoryUser = directoryUserForConnection(connection);
        if (directoryUser == null) {
          continue;
        }
        for (final profile in directoryUser.profiles) {
          pool.add(
            SocialProfileRef(
              accountId: directoryUser.id,
              accountName: directoryUser.name,
              profile: profile,
              isSelf: false,
            ),
          );
        }
      }
    }
    return pool;
  }

  Future<List<SocialRankItem>> _buildRankings(String metric) async {
    if (isRankMetricSelfOnly(metric)) {
      final pool = _rankPool(selfOnly: true);
      return metric == 'mealPlan'
          ? _buildMealPlanRankings(pool)
          : _buildRoutineRankings(pool);
    }

    final pool = _rankPool(selfOnly: false);
    if (pool.isEmpty) {
      return const <SocialRankItem>[];
    }

    switch (metric) {
      case 'water':
        return _buildWaterRankings(pool);
      case 'nutrition':
        return _buildNutritionRankings(pool);
      case 'steps':
      default:
        return _buildStepsRankings(pool);
    }
  }

  Future<Map<String, List<StepEntryModel>>> _stepHistoryByAccount(
    Set<String> accountIds,
  ) async {
    final result = <String, List<StepEntryModel>>{};
    for (final accountId in accountIds) {
      final categories = _categoriesForAccount(accountId);
      result[accountId] = categories.contains(SharingCategories.steps)
          ? await _repository.getStepHistory(accountId)
          : <StepEntryModel>[];
    }
    return result;
  }

  Future<Map<String, List<FoodEntryModel>>> _foodHistoryByAccount(
    Set<String> accountIds,
  ) async {
    final result = <String, List<FoodEntryModel>>{};
    for (final accountId in accountIds) {
      final categories = _categoriesForAccount(accountId);
      final entries = (categories.contains(SharingCategories.meals) ||
              categories.contains(SharingCategories.water))
          ? await _repository.getFoodHistory(accountId)
          : <FoodEntryModel>[];
      result[accountId] = entries.where((entry) {
        return entry.isDrink
            ? categories.contains(SharingCategories.water)
            : categories.contains(SharingCategories.meals);
      }).toList();
    }
    return result;
  }

  Future<List<SocialRankItem>> _buildStepsRankings(
    List<SocialProfileRef> pool,
  ) async {
    final historyByAccount =
        await _stepHistoryByAccount(pool.map((ref) => ref.accountId).toSet());
    final cutoff = DateTime.now().subtract(const Duration(days: 7));

    final scores = <_RankScore>[];
    for (final ref in pool) {
      final logs = (historyByAccount[ref.accountId] ?? const <StepEntryModel>[])
          .where(
            (entry) =>
                entry.profileId == ref.profile.id && entry.date.isAfter(cutoff),
          )
          .toList();
      final totalSteps = logs.fold<int>(0, (sum, item) => sum + item.steps);
      // A profile with no steps logged at all isn't meaningfully "ranked" —
      // skip it rather than showing a misleading #1 with a zero score.
      if (totalSteps == 0) {
        continue;
      }
      scores.add(
        _RankScore(
          profileId: ref.profile.id,
          isSelf: ref.isSelf,
          label: ref.profile.name,
          context: ref.isSelf ? 'You' : ref.accountName,
          score: totalSteps.toDouble(),
          scoreLabel: '$totalSteps steps this week',
          insight: _stepsInsightText(logs, totalSteps),
        ),
      );
    }
    return _rankedItems(scores);
  }

  Future<List<SocialRankItem>> _buildWaterRankings(
    List<SocialProfileRef> pool,
  ) async {
    final historyByAccount =
        await _foodHistoryByAccount(pool.map((ref) => ref.accountId).toSet());
    final cutoff = DateTime.now().subtract(const Duration(days: 7));

    final scores = <_RankScore>[];
    for (final ref in pool) {
      final entries = (historyByAccount[ref.accountId] ?? const <FoodEntryModel>[])
          .where(
            (entry) =>
                entry.profileId == ref.profile.id &&
                entry.createdAt.isAfter(cutoff),
          )
          .toList();
      final totals = NutritionTotalsEstimator.fromEntries(entries);
      if (totals.waterMl == 0) {
        continue;
      }
      scores.add(
        _RankScore(
          profileId: ref.profile.id,
          isSelf: ref.isSelf,
          label: ref.profile.name,
          context: ref.isSelf ? 'You' : ref.accountName,
          score: totals.waterMl.toDouble(),
          scoreLabel: '${_waterLabel(totals.waterMl)} this week',
          insight: 'Keeping hydration logged consistently.',
        ),
      );
    }
    return _rankedItems(scores);
  }

  Future<List<SocialRankItem>> _buildNutritionRankings(
    List<SocialProfileRef> pool,
  ) async {
    final historyByAccount =
        await _foodHistoryByAccount(pool.map((ref) => ref.accountId).toSet());
    final cutoff = DateTime.now().subtract(const Duration(days: 7));

    final scores = <_RankScore>[];
    for (final ref in pool) {
      final entries = (historyByAccount[ref.accountId] ?? const <FoodEntryModel>[])
          .where(
            (entry) =>
                entry.profileId == ref.profile.id &&
                entry.createdAt.isAfter(cutoff),
          )
          .toList();
      // No food logged at all this week — nothing to rank them on.
      if (entries.isEmpty) {
        continue;
      }
      final healthyDays = WellnessScoring.healthyNutritionDays(
        ref.profile,
        entries,
      );
      scores.add(
        _RankScore(
          profileId: ref.profile.id,
          isSelf: ref.isSelf,
          label: ref.profile.name,
          context: ref.isSelf ? 'You' : ref.accountName,
          score: healthyDays.toDouble(),
          scoreLabel: '$healthyDays/7 days within nutrition target',
          insight: healthyDays >= 5
              ? 'Consistently hitting nutrition targets.'
              : healthyDays >= 3
                  ? 'On target about half the week.'
                  : 'Nutrition targets rarely met this week.',
        ),
      );
    }
    return _rankedItems(scores);
  }

  Future<List<SocialRankItem>> _buildMealPlanRankings(
    List<SocialProfileRef> pool,
  ) async {
    final today = _dateOnly(DateTime.now());
    final windowStart = today.subtract(const Duration(days: 6));

    final scores = <_RankScore>[];
    for (final ref in pool) {
      final plans = await _mealPlanRepository.getMealPlans(
        userId: ref.accountId,
        profileId: ref.profile.id,
      );
      final logs = await _mealPlanRepository.getItemLogs(
        userId: ref.accountId,
        profileId: ref.profile.id,
        start: windowStart,
        end: today,
      );

      final adherence = WellnessScoring.mealPlanAdherence(
        plans: plans,
        logs: logs,
        windowStart: windowStart,
        today: today,
      );
      // No meal plan (or nothing scheduled this week) — don't rank them.
      if (!adherence.hasPlan) {
        continue;
      }
      final percent = adherence.percent!;
      scores.add(
        _RankScore(
          profileId: ref.profile.id,
          isSelf: ref.isSelf,
          label: ref.profile.name,
          context: 'You',
          score: percent.toDouble(),
          scoreLabel: '$percent% followed this week',
          insight: _adherenceInsight(percent),
        ),
      );
    }
    return _rankedItems(scores);
  }

  Future<List<SocialRankItem>> _buildRoutineRankings(
    List<SocialProfileRef> pool,
  ) async {
    final today = _dateOnly(DateTime.now());
    final windowStart = today.subtract(const Duration(days: 6));

    final scores = <_RankScore>[];
    for (final ref in pool) {
      final plans = await _routinePlanRepository.getRoutinePlans(
        userId: ref.accountId,
        profileId: ref.profile.id,
      );
      final logs = await _routinePlanRepository.getItemLogs(
        userId: ref.accountId,
        profileId: ref.profile.id,
        start: windowStart,
        end: today,
      );

      final adherence = WellnessScoring.routinePlanAdherence(
        plans: plans,
        logs: logs,
        windowStart: windowStart,
        today: today,
      );
      if (!adherence.hasPlan) {
        continue;
      }
      final percent = adherence.percent!;
      scores.add(
        _RankScore(
          profileId: ref.profile.id,
          isSelf: ref.isSelf,
          label: ref.profile.name,
          context: 'You',
          score: percent.toDouble(),
          scoreLabel: '$percent% done this week',
          insight: _adherenceInsight(percent),
        ),
      );
    }
    return _rankedItems(scores);
  }

  String _adherenceInsight(int percent) {
    if (percent >= 80) {
      return 'Excellent adherence this week.';
    }
    if (percent >= 50) {
      return 'Decent adherence, room to improve.';
    }
    return 'Adherence has been low this week.';
  }

  String _waterLabel(int amountMl) {
    if (amountMl >= 1000) {
      return '${(amountMl / 1000).toStringAsFixed(1)} L';
    }
    return '$amountMl ml';
  }

  DateTime _dateOnly(DateTime date) => WellnessScoring.dateOnly(date);

  String _stepsInsightText(List<StepEntryModel> logs, int totalSteps) {
    if (logs.isEmpty) {
      return 'No recent step history to rank yet.';
    }
    final avg = totalSteps ~/ logs.length;
    if (avg >= 9000) {
      return 'Strong activity level this week.';
    }
    if (avg >= 5000) {
      return 'Moderate activity level this week.';
    }
    return 'Lower activity level this week.';
  }

  List<SocialRankItem> _rankedItems(List<_RankScore> scores) {
    scores.sort((a, b) => b.score.compareTo(a.score));
    return scores
        .map(
          (item) => SocialRankItem(
            profileId: item.profileId,
            isSelf: item.isSelf,
            displayName: item.label,
            contextLabel: item.context,
            scoreLabel: item.scoreLabel,
            insight: item.insight,
          ),
        )
        .toList();
  }

  Future<void> _loadDirectoryUsers(List<ConnectionModel> items) async {
    final emails = items
        .map((connection) => connection.otherEmailFor(currentEmail))
        .map((email) => email.trim().toLowerCase())
        .toSet()
        .toList();

    if (emails.isEmpty) {
      _directoryUsersByEmail.clear();
      return;
    }

    final users = await _repository.getDirectoryUsersByEmails(emails);
    _directoryUsersByEmail
      ..clear()
      ..addEntries(
        users.map(
          (user) => MapEntry(user.email.trim().toLowerCase(), user),
        ),
      );
  }

  @override
  void onClose() {
    emailController.dispose();
    super.onClose();
  }
}

class _RankScore {
  const _RankScore({
    required this.profileId,
    required this.isSelf,
    required this.label,
    required this.context,
    required this.score,
    required this.scoreLabel,
    required this.insight,
  });

  final String profileId;
  final bool isSelf;
  final String label;
  final String context;
  final double score;
  final String scoreLabel;
  final String insight;
}
