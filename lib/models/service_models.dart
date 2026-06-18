import 'enums.dart';

/// Collection: service_categories
class ServiceCategory {
  final String id;
  final String name;
  final String iconName;
  final String description;
  final bool trending;

  const ServiceCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.description,
    this.trending = false,
  });
}

/// Collection: service_subcategories
class ServiceSubcategory {
  final String id;
  final String categoryId;
  final String name;

  const ServiceSubcategory({
    required this.id,
    required this.categoryId,
    required this.name,
  });
}

/// Collection: services — a concrete offering listed by a provider.
class Service {
  final String id;
  final String providerUserId;
  final String categoryId;
  final String? subcategoryId;
  String title;
  String description;
  double price;
  bool fixedPrice; // false => starting-at / hourly
  bool instantBooking;
  int durationMinutes;
  List<String> aiTags;
  bool active;

  Service({
    required this.id,
    required this.providerUserId,
    required this.categoryId,
    this.subcategoryId,
    required this.title,
    required this.description,
    required this.price,
    this.fixedPrice = false,
    this.instantBooking = true,
    this.durationMinutes = 60,
    this.aiTags = const [],
    this.active = true,
  });
}

/// Collection: availability — weekly schedule + blackout dates per provider.
class AvailabilityRule {
  final String id;
  final String providerUserId;
  final int weekday; // 1 = Monday … 7 = Sunday
  final int startHour;
  final int endHour;
  bool enabled;

  AvailabilityRule({
    required this.id,
    required this.providerUserId,
    required this.weekday,
    required this.startHour,
    required this.endHour,
    this.enabled = true,
  });
}

class BlackoutDate {
  final String id;
  final String providerUserId;
  final DateTime date;
  final String reason;

  BlackoutDate({
    required this.id,
    required this.providerUserId,
    required this.date,
    this.reason = '',
  });
}

/// Collection: portfolios
class Portfolio {
  final String id;
  final String providerUserId;
  String title;
  String description;

  Portfolio({
    required this.id,
    required this.providerUserId,
    required this.title,
    this.description = '',
  });
}

/// Collection: portfolio_media
class PortfolioMedia {
  final String id;
  final String portfolioId;
  final MediaType type;
  final String url;
  String caption;
  final bool isBeforeAfter;
  List<String> aiTags;

  PortfolioMedia({
    required this.id,
    required this.portfolioId,
    required this.type,
    required this.url,
    this.caption = '',
    this.isBeforeAfter = false,
    this.aiTags = const [],
  });
}

/// Collection: featured_listings
class FeaturedListing {
  final String id;
  final String providerUserId;
  final DateTime startsAt;
  final DateTime endsAt;
  final String placement; // home_hero | category_top | search_boost

  FeaturedListing({
    required this.id,
    required this.providerUserId,
    required this.startsAt,
    required this.endsAt,
    this.placement = 'search_boost',
  });

  bool get isActive {
    final now = DateTime.now();
    return now.isAfter(startsAt) && now.isBefore(endsAt);
  }
}

/// Collection: promo_codes
class PromoCode {
  final String id;
  final String code;
  final double percentOff;
  final DateTime expiresAt;
  bool active;

  PromoCode({
    required this.id,
    required this.code,
    required this.percentOff,
    required this.expiresAt,
    this.active = true,
  });
}
