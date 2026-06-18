import 'enums.dart';

/// Core account record (collection: users).
class AppUser {
  final String id;
  final String email;
  String password; // mock auth only — replace with a real auth backend.
  final UserRole role;
  String name;
  String? photoUrl;
  String? phone;
  final DateTime createdAt;
  bool suspended;
  bool onboardingComplete;

  AppUser({
    required this.id,
    required this.email,
    required this.password,
    required this.role,
    required this.name,
    this.photoUrl,
    this.phone,
    required this.createdAt,
    this.suspended = false,
    this.onboardingComplete = false,
  });
}

/// Collection: addresses
class Address {
  final String id;
  final String userId;
  String label;
  String line1;
  String city;
  String state;
  String zip;
  bool isDefault;

  Address({
    required this.id,
    required this.userId,
    required this.label,
    required this.line1,
    required this.city,
    required this.state,
    required this.zip,
    this.isDefault = false,
  });

  String get full => '$line1, $city, $state $zip';
}

/// Collection: customer_profiles
class CustomerProfile {
  final String userId;
  List<String> preferredCategoryIds;
  String? notes;

  CustomerProfile({
    required this.userId,
    this.preferredCategoryIds = const [],
    this.notes,
  });
}

/// Collection: provider_profiles
class ProviderProfile {
  final String userId;
  String headline;
  String bio;
  List<String> categoryIds;
  List<String> skills;
  List<String> certifications;
  List<String> licenses;
  int yearsExperience;
  String serviceArea;
  double hourlyRate;
  double calloutFee;
  String workingHours;
  VerificationStatus verification;
  bool instantBooking;
  bool featured;
  double rating;
  int reviewCount;
  int completedJobs;
  double responseRate;
  double completionRate;
  int responseMinutes;
  String? companyId;

  ProviderProfile({
    required this.userId,
    required this.headline,
    required this.bio,
    required this.categoryIds,
    this.skills = const [],
    this.certifications = const [],
    this.licenses = const [],
    this.yearsExperience = 0,
    this.serviceArea = '',
    this.hourlyRate = 0,
    this.calloutFee = 0,
    this.workingHours = 'Mon–Fri, 8am–6pm',
    this.verification = VerificationStatus.unverified,
    this.instantBooking = true,
    this.featured = false,
    this.rating = 0,
    this.reviewCount = 0,
    this.completedJobs = 0,
    this.responseRate = 0,
    this.completionRate = 0,
    this.responseMinutes = 60,
    this.companyId,
  });

  bool get isVerified => verification == VerificationStatus.verified;
}

/// Collection: company_profiles
class CompanyProfile {
  final String userId;
  String legalName;
  String description;
  String? logoUrl;
  String website;
  int teamSize;
  int foundedYear;
  List<String> teamMemberUserIds;

  CompanyProfile({
    required this.userId,
    required this.legalName,
    required this.description,
    this.logoUrl,
    this.website = '',
    this.teamSize = 1,
    this.foundedYear = 2020,
    this.teamMemberUserIds = const [],
  });
}

/// Collection: verification_requests
class VerificationRequest {
  final String id;
  final String providerUserId;
  final DateTime submittedAt;
  VerificationStatus status;
  String documentsNote;
  String? adminNote;

  VerificationRequest({
    required this.id,
    required this.providerUserId,
    required this.submittedAt,
    this.status = VerificationStatus.pending,
    this.documentsNote = '',
    this.adminNote,
  });
}

/// Collection: admin_actions
class AdminAction {
  final String id;
  final String adminUserId;
  final String action;
  final String targetType;
  final String targetId;
  final DateTime at;

  AdminAction({
    required this.id,
    required this.adminUserId,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.at,
  });
}
