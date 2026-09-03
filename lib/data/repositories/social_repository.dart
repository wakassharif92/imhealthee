import '../models/connection_model.dart';
import '../models/account_profile_model.dart';
import '../models/food_entry_model.dart';
import '../models/sharing_preferences_model.dart';
import '../models/social_feed_item.dart';
import '../models/step_entry_model.dart';
import '../models/user_model.dart';
import '../providers/food_provider.dart';
import '../providers/social_provider.dart';
import '../providers/step_provider.dart';

class SocialRepository {
  SocialRepository(this._socialProvider, this._foodProvider, this._stepProvider);

  final SocialProvider _socialProvider;
  final FoodProvider _foodProvider;
  final StepProvider _stepProvider;

  Future<void> upsertAppUser(UserModel user) {
    return _socialProvider.upsertAppUser(user);
  }

  Future<List<UserModel>> searchUsersByEmail({
    required String query,
    required String currentEmail,
  }) {
    return _socialProvider.searchUsersByEmail(
      query: query,
      currentEmail: currentEmail,
    );
  }

  Future<UserModel?> findDirectoryUserByEmail(String email) {
    return _socialProvider.findDirectoryUserByEmail(email);
  }

  Future<List<UserModel>> getDirectoryUsersByEmails(List<String> emails) {
    return _socialProvider.getDirectoryUsersByEmails(emails);
  }

  Future<List<ConnectionModel>> getConnections(String currentEmail) {
    return _socialProvider.fetchConnections(currentEmail);
  }

  Future<void> sendInvitation({
    required String senderEmail,
    required String senderName,
    required String recipientEmail,
    required String recipientName,
  }) {
    return _socialProvider.sendInvitation(
      senderEmail: senderEmail,
      senderName: senderName,
      recipientEmail: recipientEmail,
      recipientName: recipientName,
    );
  }

  Future<void> acceptInvitation(String connectionId) {
    return _socialProvider.acceptInvitation(connectionId);
  }

  Future<List<FoodEntryModel>> getFoodHistory(String userId) {
    return _foodProvider.fetchFoodLogsForUser(userId);
  }

  Future<List<StepEntryModel>> getStepHistory(String userId) {
    return _stepProvider.fetchRemoteStepLogsForUser(userId);
  }

  Future<List<SocialFeedItem>> getSharedFeed(String currentEmail) async {
    final connections = await getConnections(currentEmail);
    final connectedConnections = connections
        .where((connection) => connection.isConnectedFor(currentEmail))
        .toList();
    if (connectedConnections.isEmpty) {
      return const <SocialFeedItem>[];
    }

    final sharedCategories = await getSharedCategoriesForViewer(
      viewerEmail: currentEmail,
      connections: connectedConnections,
    );

    final connectedEmails = connectedConnections
        .map(
          (connection) =>
              connection.otherEmailFor(currentEmail).trim().toLowerCase(),
        )
        .where(
          (email) =>
              sharedCategories[email]?.contains(SharingCategories.meals) ==
                  true ||
              sharedCategories[email]?.contains(SharingCategories.water) ==
                  true,
        )
        .toSet()
        .toList();

    if (connectedEmails.isEmpty) {
      return const <SocialFeedItem>[];
    }

    final directoryUsers = await getDirectoryUsersByEmails(connectedEmails);
    if (directoryUsers.isEmpty) {
      return const <SocialFeedItem>[];
    }

    final logs = await _foodProvider.fetchFoodLogsForUsers(
      directoryUsers.map((user) => user.id).toList(),
    );

    final usersById = {
      for (final user in directoryUsers) user.id: user,
    };

    final items = <SocialFeedItem>[];
    for (final log in logs) {
      final user = usersById[log.userId];
      if (user == null) {
        continue;
      }
      final categories = sharedCategories[user.email.trim().toLowerCase()] ??
          SharingCategories.defaults;
      final isShared = log.isDrink
          ? categories.contains(SharingCategories.water)
          : categories.contains(SharingCategories.meals);
      if (!isShared) {
        continue;
      }
      items.add(
        SocialFeedItem(
          userId: user.id,
          userName: user.name,
          userEmail: user.email,
          profileName: _profileNameFor(user, log.profileId),
          entry: log,
        ),
      );
    }

    items.sort((a, b) => b.entry.createdAt.compareTo(a.entry.createdAt));
    return items;
  }

  /// Maps each connected account's email (lowercased) to the categories
  /// *they* have chosen to share with [viewerEmail] — i.e. what the viewer
  /// is allowed to see of theirs. Connections with no saved preference yet
  /// fall back to [SharingCategories.defaults] (meals only — matches what
  /// every connection shared before this preference existed).
  Future<Map<String, Set<String>>> getSharedCategoriesForViewer({
    required String viewerEmail,
    required List<ConnectionModel> connections,
  }) async {
    final connected = connections
        .where((connection) => connection.isConnectedFor(viewerEmail))
        .toList();
    if (connected.isEmpty) {
      return const <String, Set<String>>{};
    }

    final prefsByKey = await _socialProvider.fetchSharingPreferences(
      connected.map((connection) => connection.id).toList(),
    );

    final result = <String, Set<String>>{};
    for (final connection in connected) {
      final ownerEmail =
          connection.otherEmailFor(viewerEmail).trim().toLowerCase();
      final pref = prefsByKey['${connection.id}:$ownerEmail'];
      result[ownerEmail] = pref?.categories ?? SharingCategories.defaults;
    }
    return result;
  }

  /// What the current user (as owner) has chosen to share with the other
  /// side of [connectionId] — used to pre-fill the sharing-settings sheet.
  Future<SharingPreferencesModel> getSharingPreferences({
    required String connectionId,
    required String ownerEmail,
  }) async {
    final normalized = ownerEmail.trim().toLowerCase();
    final prefsByKey =
        await _socialProvider.fetchSharingPreferences([connectionId]);
    return prefsByKey['$connectionId:$normalized'] ??
        SharingPreferencesModel.defaultsFor(
          connectionId: connectionId,
          ownerEmail: normalized,
        );
  }

  Future<SharingPreferencesModel> setSharingPreferences({
    required String connectionId,
    required String ownerEmail,
    required Set<String> categories,
  }) {
    return _socialProvider.upsertSharingPreferences(
      SharingPreferencesModel(
        connectionId: connectionId,
        ownerEmail: ownerEmail.trim().toLowerCase(),
        categories: categories,
      ),
    );
  }

  String _profileNameFor(UserModel user, String profileId) {
    final profile = user.profiles.cast<AccountProfileModel?>().firstWhere(
          (item) => item?.id == profileId,
          orElse: () => null,
        );
    if (profile == null) {
      return 'Profile';
    }
    return profile.name;
  }
}
