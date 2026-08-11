import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/session_service.dart';
import '../../../data/models/account_profile_model.dart';
import '../../../data/models/connection_model.dart';
import '../../../data/models/food_entry_model.dart';
import '../../../data/models/social_feed_item.dart';
import '../../../data/models/step_entry_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/social_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../steps/utils/steps_analytics.dart';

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
    required this.displayName,
    required this.contextLabel,
    required this.scoreLabel,
    required this.insight,
  });

  final String displayName;
  final String contextLabel;
  final String scoreLabel;
  final String insight;
}

class SocialController extends GetxController {
  final _repository = Get.find<SocialRepository>();
  final _userRepository = Get.find<UserRepository>();
  final _session = Get.find<SessionService>();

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
  final selectedRankScope = 'circle'.obs;
  final selectedRankMetric = 'steps'.obs;
  final rankItems = <SocialRankItem>[].obs;

  final Map<String, UserModel> _directoryUsersByEmail = <String, UserModel>{};
  final Map<String, List<SocialRankItem>> _rankCache =
      <String, List<SocialRankItem>>{};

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
      return await _repository.getFoodHistory(directoryUser.id);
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

    final history = await _repository.getStepHistory(directoryUser.id);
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
    final feedItems = await _repository.getSharedFeed(currentEmail);
    sharedFeed.assignAll(feedItems);
  }

  Future<void> loadRankings() async {
    isLoadingRank.value = true;
    try {
      const cacheKey = 'circle:steps';
      final items = await _buildCircleStepsRankings();
      rankItems.assignAll(items);
      _rankCache[cacheKey] = List<SocialRankItem>.from(items);
    } catch (error) {
      Get.snackbar('Rank', '$error');
    } finally {
      isLoadingRank.value = false;
    }
  }

  void setRankScope(String scope) {
    if (selectedRankScope.value == scope) {
      return;
    }
    selectedRankScope.value = scope;
    _restoreOrLoadRankings();
  }

  void setRankMetric(String metric) {
    if (selectedRankMetric.value == metric) {
      return;
    }
    selectedRankMetric.value = metric;
    _restoreOrLoadRankings();
  }

  Future<void> _restoreOrLoadRankings() async {
    const cacheKey = 'circle:steps';
    final cached = _rankCache[cacheKey];
    if (cached != null) {
      rankItems.assignAll(cached);
      return;
    }
    await loadRankings();
  }

  Future<List<SocialRankItem>> _buildCircleStepsRankings() async {
    final items = <_RankScore>[];
    for (final connection in connectedConnections) {
      final directoryUser = directoryUserForConnection(connection);
      if (directoryUser == null) {
        continue;
      }

      final snapshot = await loadStepsForConnection(connection);
      final recentLogs = _recentStepLogs(snapshot.history);
      final totalSteps =
          recentLogs.fold<int>(0, (sum, item) => sum + item.steps);
      items.add(
        _RankScore(
          label: directoryUser.name,
          context: directoryUser.email,
          score: totalSteps.toDouble(),
          scoreLabel: '$totalSteps steps this week',
          insight: _stepsInsightText(recentLogs, totalSteps),
        ),
      );
    }

    return _rankedItems(items);
  }

  List<StepEntryModel> _recentStepLogs(List<StepEntryModel> logs) {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return logs.where((entry) => entry.date.isAfter(cutoff)).toList();
  }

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
    required this.label,
    required this.context,
    required this.score,
    required this.scoreLabel,
    required this.insight,
  });

  final String label;
  final String context;
  final double score;
  final String scoreLabel;
  final String insight;
}
