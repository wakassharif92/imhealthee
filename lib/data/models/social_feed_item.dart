import 'food_entry_model.dart';

class SocialFeedItem {
  const SocialFeedItem({
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.profileName,
    required this.entry,
  });

  final String userId;
  final String userName;
  final String userEmail;
  final String profileName;
  final FoodEntryModel entry;
}
