import 'dart:convert';

class ServiceItem {
  final String id;
  final String title;
  final String description;
  final double price;
  final int durationMinutes;
  final String category;
  final List<String> tags;

  const ServiceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.durationMinutes,
    required this.category,
    this.tags = const [],
  });

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    return ServiceItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : double.tryParse('${json['price']}') ?? 0,
      durationMinutes: (json['durationMinutes'] is num)
          ? (json['durationMinutes'] as num).toInt()
          : int.tryParse('${json['durationMinutes']}') ?? 30,
      category: (json['category'] ?? 'Standard').toString(),
      tags: (json['tags'] is List) ? (json['tags'] as List).map((e) => e.toString()).toList() : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'price': price,
        'durationMinutes': durationMinutes,
        'category': category,
        'tags': tags,
      };

  ServiceItem copyWith({
    String? title,
    String? description,
    double? price,
    int? durationMinutes,
    String? category,
  }) {
    return ServiceItem(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      category: category ?? this.category,
      tags: tags,
    );
  }
}

class DayAvailability {
  final String day;
  final bool enabled;
  final String startTime;
  final String endTime;
  final int slotDurationMinutes;

  const DayAvailability({
    required this.day,
    required this.enabled,
    required this.startTime,
    required this.endTime,
    this.slotDurationMinutes = 30,
  });

  factory DayAvailability.fromJson(Map<String, dynamic> json) {
    return DayAvailability(
      day: (json['day'] ?? 'Monday').toString(),
      enabled: json['enabled'] == true,
      startTime: (json['startTime'] ?? '09:00').toString(),
      endTime: (json['endTime'] ?? '17:00').toString(),
      slotDurationMinutes: (json['slotDurationMinutes'] is num)
          ? (json['slotDurationMinutes'] as num).toInt()
          : 30,
    );
  }

  Map<String, dynamic> toJson() => {
        'day': day,
        'enabled': enabled,
        'startTime': startTime,
        'endTime': endTime,
        'slotDurationMinutes': slotDurationMinutes,
      };

  DayAvailability copyWith({
    bool? enabled,
    String? startTime,
    String? endTime,
    int? slotDurationMinutes,
  }) {
    return DayAvailability(
      day: day,
      enabled: enabled ?? this.enabled,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      slotDurationMinutes: slotDurationMinutes ?? this.slotDurationMinutes,
    );
  }
}

class GalleryItem {
  final String id;
  final String url;
  final String? caption;
  final String? category;

  const GalleryItem({
    required this.id,
    required this.url,
    this.caption,
    this.category,
  });

  factory GalleryItem.fromJson(Map<String, dynamic> json) {
    return GalleryItem(
      id: (json['id'] ?? '').toString(),
      url: (json['imageUrl'] ?? json['url'] ?? '').toString(),
      caption: json['caption']?.toString(),
      category: json['category']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'imageUrl': url,
        'url': url,
        if (caption != null) 'caption': caption,
        if (category != null) 'category': category,
      };
}

class AppointmentItem {
  final String id;
  final String profileId;
  final String serviceId;
  final String serviceTitle;
  final String clientName;
  final String clientEmail;
  final String clientPhone;
  final String appointmentDate;
  final String appointmentTime;
  final String notes;
  final String status;
  final String? actionToken;
  final String createdAt;

  const AppointmentItem({
    required this.id,
    required this.profileId,
    required this.serviceId,
    required this.serviceTitle,
    required this.clientName,
    required this.clientEmail,
    required this.clientPhone,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.notes,
    required this.status,
    this.actionToken,
    required this.createdAt,
  });

  factory AppointmentItem.fromJson(Map<String, dynamic> json) {
    return AppointmentItem(
      id: (json['id'] ?? '').toString(),
      profileId: (json['profileId'] ?? '').toString(),
      serviceId: (json['serviceId'] ?? '').toString(),
      serviceTitle: (json['serviceTitle'] ?? 'Consultation').toString(),
      clientName: (json['clientName'] ?? 'Client').toString(),
      clientEmail: (json['clientEmail'] ?? '').toString(),
      clientPhone: (json['clientPhone'] ?? '').toString(),
      appointmentDate: (json['appointmentDate'] ?? '').toString(),
      appointmentTime: (json['appointmentTime'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      actionToken: json['actionToken']?.toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  AppointmentItem copyWith({String? status}) {
    return AppointmentItem(
      id: id,
      profileId: profileId,
      serviceId: serviceId,
      serviceTitle: serviceTitle,
      clientName: clientName,
      clientEmail: clientEmail,
      clientPhone: clientPhone,
      appointmentDate: appointmentDate,
      appointmentTime: appointmentTime,
      notes: notes,
      status: status ?? this.status,
      actionToken: actionToken,
      createdAt: createdAt,
    );
  }
}

class PlanCapabilities {
  final int maxServices;
  final int? maxGalleryImages;
  final List<String> allowedLayouts;
  final List<String> allowedViewModes;
  final bool allowCustomCss;
  final bool allowThemeOverrides;
  final bool allowHideBranding;
  final bool allowGoogleReviews;

  const PlanCapabilities({
    this.maxServices = 5,
    this.maxGalleryImages = 6,
    this.allowedLayouts = const ['classic'],
    this.allowedViewModes = const ['portfolio'],
    this.allowCustomCss = false,
    this.allowThemeOverrides = false,
    this.allowHideBranding = false,
    this.allowGoogleReviews = true,
  });

  factory PlanCapabilities.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PlanCapabilities();
    return PlanCapabilities(
      maxServices: (json['maxServices'] is num) ? (json['maxServices'] as num).toInt() : 5,
      maxGalleryImages: (json['maxGalleryImages'] is num) ? (json['maxGalleryImages'] as num).toInt() : null,
      allowedLayouts: (json['allowedLayouts'] is List)
          ? (json['allowedLayouts'] as List).map((e) => e.toString()).toList()
          : const ['classic'],
      allowedViewModes: (json['allowedViewModes'] is List)
          ? (json['allowedViewModes'] as List).map((e) => e.toString()).toList()
          : const ['portfolio'],
      allowCustomCss: json['allowCustomCss'] == true,
      allowThemeOverrides: json['allowThemeOverrides'] == true,
      allowHideBranding: json['allowHideBranding'] == true,
      allowGoogleReviews: json['allowGoogleReviews'] != false,
    );
  }
}

class UserProfile {
  final String id;
  final String slug;
  final String name;
  final String profession;
  final String headline;
  final String bio;
  final String avatarUrl;
  final String email;
  final String phone;
  final String location;
  final String country;
  final String currency;
  final String timezone;
  final String timingsNote;
  final String serviceMode;
  final String plan;
  final PlanCapabilities capabilities;
  final String theme;
  final String viewMode;
  final String borderStyle;
  final String layoutVariant;
  final bool hideBranding;
  final String? customDomain;
  final String? googleReviewUrl;
  final List<String> credentials;
  final List<ServiceItem> services;
  final List<DayAvailability> availability;
  final List<String> blockedDates;
  final List<GalleryItem> gallery;
  final Map<String, dynamic> raw;

  const UserProfile({
    required this.id,
    required this.slug,
    required this.name,
    required this.profession,
    required this.headline,
    required this.bio,
    required this.avatarUrl,
    required this.email,
    required this.phone,
    required this.location,
    required this.country,
    required this.currency,
    required this.timezone,
    required this.timingsNote,
    required this.serviceMode,
    required this.plan,
    required this.capabilities,
    required this.theme,
    required this.viewMode,
    required this.borderStyle,
    required this.layoutVariant,
    required this.hideBranding,
    this.customDomain,
    this.googleReviewUrl,
    required this.credentials,
    required this.services,
    required this.availability,
    required this.blockedDates,
    required this.gallery,
    required this.raw,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      profession: (json['profession'] ?? 'doctor').toString(),
      headline: (json['headline'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      avatarUrl: (json['avatarUrl'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      country: (json['country'] ?? 'United States').toString(),
      currency: (json['currency'] ?? 'USD').toString(),
      timezone: (json['timezone'] ?? 'America/New_York').toString(),
      timingsNote: (json['timingsNote'] ?? '').toString(),
      serviceMode: (json['serviceMode'] ?? 'clinic').toString(),
      plan: (json['subscriptionPlan'] ?? json['plan'] ?? 'basic').toString(),
      capabilities: PlanCapabilities.fromJson(
        json['capabilities'] is Map<String, dynamic> ? json['capabilities'] as Map<String, dynamic> : null,
      ),
      theme: (json['theme'] ?? 'medical-teal').toString(),
      viewMode: (json['viewMode'] ?? 'light').toString(),
      borderStyle: (json['borderStyle'] ?? 'rounded').toString(),
      layoutVariant: (json['layoutVariant'] ?? 'standard').toString(),
      hideBranding: json['hideBranding'] == true,
      customDomain: json['customDomain']?.toString(),
      googleReviewUrl: json['googleReviewUrl']?.toString(),
      credentials: (json['credentials'] is List)
          ? (json['credentials'] as List).map((e) => e.toString()).toList()
          : const [],
      services: (json['services'] is List)
          ? (json['services'] as List)
              .whereType<Map<String, dynamic>>()
              .map(ServiceItem.fromJson)
              .toList()
          : const [],
      availability: (json['availability'] is List)
          ? (json['availability'] as List)
              .whereType<Map<String, dynamic>>()
              .map(DayAvailability.fromJson)
              .toList()
          : const [],
      blockedDates: (json['blockedDates'] is List)
          ? (json['blockedDates'] as List).map((e) => e.toString()).toList()
          : const [],
      gallery: (json['gallery'] is List)
          ? (json['gallery'] as List)
              .whereType<Map<String, dynamic>>()
              .map(GalleryItem.fromJson)
              .toList()
          : const [],
      raw: Map<String, dynamic>.from(json),
    );
  }

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(raw);
}
