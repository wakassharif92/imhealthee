class FoodEntryModel {
  const FoodEntryModel({
    required this.id,
    required this.userId,
    required this.profileId,
    required this.createdAt,
    required this.visibility,
    this.text,
    this.imageUrl,
  });

  final String id;
  final String userId;
  final String profileId;
  final String? text;
  final String? imageUrl;
  final DateTime createdAt;
  final String visibility;

  factory FoodEntryModel.fromJson(Map<String, dynamic> json) {
    final userId = json['userId'] ?? json['user_id'];
    final profileId = json['profileId'] ?? json['profile_id'];
    final text = json['text'];
    final imageUrl = json['imageUrl'] ?? json['image_url'];
    final createdAt = json['createdAt'] ?? json['created_at'];
    final visibility = json['visibility'];
    final id = json['id'];

    return FoodEntryModel(
      id: '$id',
      userId: '$userId',
      profileId: profileId as String? ?? '',
      text: text as String?,
      imageUrl: imageUrl as String?,
      createdAt: DateTime.parse('$createdAt'),
      visibility: '$visibility',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'profileId': profileId,
      'text': text,
      'imageUrl': imageUrl,
      'createdAt': createdAt.toIso8601String(),
      'visibility': visibility,
    };
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'user_id': userId,
      'profile_id': profileId,
      'text': text,
      'image_url': imageUrl,
      'created_at': createdAt.toIso8601String(),
      'visibility': visibility,
    };
  }
}
