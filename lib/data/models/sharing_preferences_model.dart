/// The fixed set of data categories a connection can choose to share.
class SharingCategories {
  static const meals = 'meals';
  static const water = 'water';
  static const steps = 'steps';
  static const medicines = 'medicines';
  static const vitals = 'vitals';
  static const appointments = 'appointments';
  static const reports = 'reports';
  static const routinePlan = 'routine_plan';
  static const macros = 'macros';
  static const overallStats = 'overall_stats';

  static const all = [
    meals,
    water,
    steps,
    medicines,
    vitals,
    appointments,
    reports,
    routinePlan,
    macros,
    overallStats,
  ];

  /// What every connection shared before this preference existed — food
  /// (meals) was always visible to every accepted connection, nothing else
  /// was. New/never-configured connections keep exactly this default so
  /// nothing is silently exposed or silently hidden by shipping this.
  static const Set<String> defaults = {meals};

  static String labelFor(String category) {
    switch (category) {
      case meals:
        return 'Meals';
      case water:
        return 'Water log';
      case steps:
        return 'Steps';
      case medicines:
        return 'Medicines';
      case vitals:
        return 'Vitals';
      case appointments:
        return 'Appointments';
      case reports:
        return 'Reports';
      case routinePlan:
        return 'Routine plan';
      case macros:
        return 'Macros';
      case overallStats:
        return 'Overall stats';
      default:
        return category;
    }
  }
}

/// One direction of sharing for one connection: what [ownerEmail] has
/// chosen to share with the other person on connection [connectionId].
class SharingPreferencesModel {
  const SharingPreferencesModel({
    required this.connectionId,
    required this.ownerEmail,
    required this.categories,
  });

  final String connectionId;
  final String ownerEmail;
  final Set<String> categories;

  bool isShared(String category) => categories.contains(category);

  factory SharingPreferencesModel.defaultsFor({
    required String connectionId,
    required String ownerEmail,
  }) {
    return SharingPreferencesModel(
      connectionId: connectionId,
      ownerEmail: ownerEmail,
      categories: SharingCategories.defaults,
    );
  }

  factory SharingPreferencesModel.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'];
    return SharingPreferencesModel(
      connectionId: '${json['connectionId'] ?? json['connection_id']}',
      ownerEmail: '${json['ownerEmail'] ?? json['owner_email']}',
      categories: rawCategories is List
          ? rawCategories.map((item) => '$item').toSet()
          : SharingCategories.defaults,
    );
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'connection_id': connectionId,
      'owner_email': ownerEmail,
      'categories': categories.toList(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}
