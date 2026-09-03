class RemoteAppConfigModel {
  const RemoteAppConfigModel({
    required this.maintenanceMode,
    this.message,
    this.maintenanceUntil,
    this.title,
    this.appVersionIos,
    this.forceUpdateIos,
    this.externalLink,
    this.appVersionAndroid,
    this.forceUpdateAndroid,
    required this.isAnnouncement,
    this.announcementMessage,
    this.isOfferActive = false,
    this.offerMonthlyOriginalPrice,
    this.offerYearlyOriginalPrice,
    this.offerBadgeLabel,
  });

  final bool maintenanceMode;
  final String? message;
  final DateTime? maintenanceUntil;
  final String? title;
  final String? appVersionIos;
  final bool? forceUpdateIos;
  final bool? externalLink;
  final String? appVersionAndroid;
  final bool? forceUpdateAndroid;
  final bool isAnnouncement;
  final String? announcementMessage;
  final bool isOfferActive;
  final String? offerMonthlyOriginalPrice;
  final String? offerYearlyOriginalPrice;
  final String? offerBadgeLabel;

  factory RemoteAppConfigModel.fromJson(Map<String, dynamic> json) {
    return RemoteAppConfigModel(
      maintenanceMode: json['maintenance_mode'] as bool? ?? false,
      message: json['message'] as String?,
      maintenanceUntil: json['maintenance_until'] != null
          ? DateTime.tryParse('${json['maintenance_until']}')
          : null,
      title: json['title'] as String?,
      appVersionIos: json['app_version_ios'] as String?,
      forceUpdateIos: json['force_update_ios'] as bool?,
      externalLink: json['external_link'] as bool?,
      appVersionAndroid: json['app_version_android'] as String?,
      forceUpdateAndroid: json['force_update_android'] as bool?,
      isAnnouncement: json['is_announcement'] as bool? ?? false,
      announcementMessage: json['announcement_message'] as String?,
      isOfferActive: json['is_offer_active'] as bool? ?? false,
      offerMonthlyOriginalPrice: json['offer_monthly_original_price'] as String?,
      offerYearlyOriginalPrice: json['offer_yearly_original_price'] as String?,
      offerBadgeLabel: json['offer_badge_label'] as String?,
    );
  }
}
