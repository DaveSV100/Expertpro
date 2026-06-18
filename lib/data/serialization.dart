// Serialization between Dart models and Supabase/Postgres rows.
//
// Column names are snake_case (matching supabase/schema.sql); enums are stored
// by their Dart `.name`. Kept in one file so the model classes stay pure.
//
// `toMap()` (object -> row) is provided as an extension per model.
// `xFromMap(row)` (row -> object) is provided as a top-level function.

import '../models/models.dart';

// ---------------------------------------------------------------------------
// Primitive coercion helpers (Postgres/PostgREST hands back dynamic JSON)
// ---------------------------------------------------------------------------
T _enumByName<T>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if ((v as Enum).name == name) return v;
  }
  return fallback;
}

DateTime _dt(Object? v) =>
    v == null ? DateTime.now() : DateTime.parse(v as String);
DateTime? _dtN(Object? v) => v == null ? null : DateTime.parse(v as String);
String _iso(DateTime d) => d.toIso8601String();
double _d(Object? v) => v == null ? 0.0 : (v as num).toDouble();
int _i(Object? v) => v == null ? 0 : (v as num).toInt();
bool _b(Object? v) => v == null ? false : v as bool;
String _s(Object? v) => v == null ? '' : v as String;
String? _sN(Object? v) => v as String?;
List<String> _sl(Object? v) =>
    v == null ? const <String>[] : (v as List).map((e) => e.toString()).toList();

// ===========================================================================
// Accounts & profiles
// ===========================================================================
extension AppUserMap on AppUser {
  Map<String, dynamic> toMap() => {
        'id': id,
        'email': email,
        'role': role.name,
        'name': name,
        'photo_url': photoUrl,
        'phone': phone,
        'created_at': _iso(createdAt),
        'suspended': suspended,
        'onboarding_complete': onboardingComplete,
      };
}

AppUser appUserFromMap(Map<String, dynamic> m) => AppUser(
      id: m['id'] as String,
      email: _s(m['email']),
      password: '', // never read back from the DB; auth handles credentials
      role: _enumByName(UserRole.values, m['role'], UserRole.customer),
      name: _s(m['name']),
      photoUrl: _sN(m['photo_url']),
      phone: _sN(m['phone']),
      createdAt: _dt(m['created_at']),
      suspended: _b(m['suspended']),
      onboardingComplete: _b(m['onboarding_complete']),
    );

extension AddressMap on Address {
  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'label': label,
        'line1': line1,
        'city': city,
        'state': state,
        'zip': zip,
        'is_default': isDefault,
      };
}

Address addressFromMap(Map<String, dynamic> m) => Address(
      id: m['id'] as String,
      userId: _s(m['user_id']),
      label: _s(m['label']),
      line1: _s(m['line1']),
      city: _s(m['city']),
      state: _s(m['state']),
      zip: _s(m['zip']),
      isDefault: _b(m['is_default']),
    );

extension CustomerProfileMap on CustomerProfile {
  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'preferred_category_ids': preferredCategoryIds,
        'notes': notes,
      };
}

CustomerProfile customerProfileFromMap(Map<String, dynamic> m) => CustomerProfile(
      userId: _s(m['user_id']),
      preferredCategoryIds: _sl(m['preferred_category_ids']),
      notes: _sN(m['notes']),
    );

extension ProviderProfileMap on ProviderProfile {
  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'headline': headline,
        'bio': bio,
        'category_ids': categoryIds,
        'skills': skills,
        'certifications': certifications,
        'licenses': licenses,
        'years_experience': yearsExperience,
        'service_area': serviceArea,
        'hourly_rate': hourlyRate,
        'callout_fee': calloutFee,
        'working_hours': workingHours,
        'verification': verification.name,
        'instant_booking': instantBooking,
        'featured': featured,
        'rating': rating,
        'review_count': reviewCount,
        'completed_jobs': completedJobs,
        'response_rate': responseRate,
        'completion_rate': completionRate,
        'response_minutes': responseMinutes,
        'company_id': companyId,
      };
}

ProviderProfile providerProfileFromMap(Map<String, dynamic> m) => ProviderProfile(
      userId: _s(m['user_id']),
      headline: _s(m['headline']),
      bio: _s(m['bio']),
      categoryIds: _sl(m['category_ids']),
      skills: _sl(m['skills']),
      certifications: _sl(m['certifications']),
      licenses: _sl(m['licenses']),
      yearsExperience: _i(m['years_experience']),
      serviceArea: _s(m['service_area']),
      hourlyRate: _d(m['hourly_rate']),
      calloutFee: _d(m['callout_fee']),
      workingHours: _s(m['working_hours']),
      verification:
          _enumByName(VerificationStatus.values, m['verification'], VerificationStatus.unverified),
      instantBooking: _b(m['instant_booking']),
      featured: _b(m['featured']),
      rating: _d(m['rating']),
      reviewCount: _i(m['review_count']),
      completedJobs: _i(m['completed_jobs']),
      responseRate: _d(m['response_rate']),
      completionRate: _d(m['completion_rate']),
      responseMinutes: _i(m['response_minutes']),
      companyId: _sN(m['company_id']),
    );

extension CompanyProfileMap on CompanyProfile {
  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'legal_name': legalName,
        'description': description,
        'logo_url': logoUrl,
        'website': website,
        'team_size': teamSize,
        'founded_year': foundedYear,
        'team_member_user_ids': teamMemberUserIds,
      };
}

CompanyProfile companyProfileFromMap(Map<String, dynamic> m) => CompanyProfile(
      userId: _s(m['user_id']),
      legalName: _s(m['legal_name']),
      description: _s(m['description']),
      logoUrl: _sN(m['logo_url']),
      website: _s(m['website']),
      teamSize: _i(m['team_size']),
      foundedYear: _i(m['founded_year']),
      teamMemberUserIds: _sl(m['team_member_user_ids']),
    );

extension VerificationRequestMap on VerificationRequest {
  Map<String, dynamic> toMap() => {
        'id': id,
        'provider_user_id': providerUserId,
        'submitted_at': _iso(submittedAt),
        'status': status.name,
        'documents_note': documentsNote,
        'admin_note': adminNote,
      };
}

VerificationRequest verificationRequestFromMap(Map<String, dynamic> m) =>
    VerificationRequest(
      id: m['id'] as String,
      providerUserId: _s(m['provider_user_id']),
      submittedAt: _dt(m['submitted_at']),
      status: _enumByName(
          VerificationStatus.values, m['status'], VerificationStatus.pending),
      documentsNote: _s(m['documents_note']),
      adminNote: _sN(m['admin_note']),
    );

extension AdminActionMap on AdminAction {
  Map<String, dynamic> toMap() => {
        'id': id,
        'admin_user_id': adminUserId,
        'action': action,
        'target_type': targetType,
        'target_id': targetId,
        'at': _iso(at),
      };
}

AdminAction adminActionFromMap(Map<String, dynamic> m) => AdminAction(
      id: m['id'] as String,
      adminUserId: _s(m['admin_user_id']),
      action: _s(m['action']),
      targetType: _s(m['target_type']),
      targetId: _s(m['target_id']),
      at: _dt(m['at']),
    );

// ===========================================================================
// Catalog
// ===========================================================================
extension ServiceCategoryMap on ServiceCategory {
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'icon_name': iconName,
        'description': description,
        'trending': trending,
      };
}

ServiceCategory serviceCategoryFromMap(Map<String, dynamic> m) => ServiceCategory(
      id: m['id'] as String,
      name: _s(m['name']),
      iconName: _s(m['icon_name']),
      description: _s(m['description']),
      trending: _b(m['trending']),
    );

extension ServiceSubcategoryMap on ServiceSubcategory {
  Map<String, dynamic> toMap() => {
        'id': id,
        'category_id': categoryId,
        'name': name,
      };
}

ServiceSubcategory serviceSubcategoryFromMap(Map<String, dynamic> m) =>
    ServiceSubcategory(
      id: m['id'] as String,
      categoryId: _s(m['category_id']),
      name: _s(m['name']),
    );

extension ServiceMap on Service {
  Map<String, dynamic> toMap() => {
        'id': id,
        'provider_user_id': providerUserId,
        'category_id': categoryId,
        'subcategory_id': subcategoryId,
        'title': title,
        'description': description,
        'price': price,
        'fixed_price': fixedPrice,
        'instant_booking': instantBooking,
        'duration_minutes': durationMinutes,
        'ai_tags': aiTags,
        'active': active,
      };
}

Service serviceFromMap(Map<String, dynamic> m) => Service(
      id: m['id'] as String,
      providerUserId: _s(m['provider_user_id']),
      categoryId: _s(m['category_id']),
      subcategoryId: _sN(m['subcategory_id']),
      title: _s(m['title']),
      description: _s(m['description']),
      price: _d(m['price']),
      fixedPrice: _b(m['fixed_price']),
      instantBooking: _b(m['instant_booking']),
      durationMinutes: _i(m['duration_minutes']),
      aiTags: _sl(m['ai_tags']),
      active: _b(m['active']),
    );

extension AvailabilityRuleMap on AvailabilityRule {
  Map<String, dynamic> toMap() => {
        'id': id,
        'provider_user_id': providerUserId,
        'weekday': weekday,
        'start_hour': startHour,
        'end_hour': endHour,
        'enabled': enabled,
      };
}

AvailabilityRule availabilityRuleFromMap(Map<String, dynamic> m) => AvailabilityRule(
      id: m['id'] as String,
      providerUserId: _s(m['provider_user_id']),
      weekday: _i(m['weekday']),
      startHour: _i(m['start_hour']),
      endHour: _i(m['end_hour']),
      enabled: _b(m['enabled']),
    );

extension BlackoutDateMap on BlackoutDate {
  Map<String, dynamic> toMap() => {
        'id': id,
        'provider_user_id': providerUserId,
        'date': _iso(date),
        'reason': reason,
      };
}

BlackoutDate blackoutDateFromMap(Map<String, dynamic> m) => BlackoutDate(
      id: m['id'] as String,
      providerUserId: _s(m['provider_user_id']),
      date: _dt(m['date']),
      reason: _s(m['reason']),
    );

extension PortfolioMap on Portfolio {
  Map<String, dynamic> toMap() => {
        'id': id,
        'provider_user_id': providerUserId,
        'title': title,
        'description': description,
      };
}

Portfolio portfolioFromMap(Map<String, dynamic> m) => Portfolio(
      id: m['id'] as String,
      providerUserId: _s(m['provider_user_id']),
      title: _s(m['title']),
      description: _s(m['description']),
    );

extension PortfolioMediaMap on PortfolioMedia {
  Map<String, dynamic> toMap() => {
        'id': id,
        'portfolio_id': portfolioId,
        'type': type.name,
        'url': url,
        'caption': caption,
        'is_before_after': isBeforeAfter,
        'ai_tags': aiTags,
      };
}

PortfolioMedia portfolioMediaFromMap(Map<String, dynamic> m) => PortfolioMedia(
      id: m['id'] as String,
      portfolioId: _s(m['portfolio_id']),
      type: _enumByName(MediaType.values, m['type'], MediaType.image),
      url: _s(m['url']),
      caption: _s(m['caption']),
      isBeforeAfter: _b(m['is_before_after']),
      aiTags: _sl(m['ai_tags']),
    );

extension FeaturedListingMap on FeaturedListing {
  Map<String, dynamic> toMap() => {
        'id': id,
        'provider_user_id': providerUserId,
        'starts_at': _iso(startsAt),
        'ends_at': _iso(endsAt),
        'placement': placement,
      };
}

FeaturedListing featuredListingFromMap(Map<String, dynamic> m) => FeaturedListing(
      id: m['id'] as String,
      providerUserId: _s(m['provider_user_id']),
      startsAt: _dt(m['starts_at']),
      endsAt: _dt(m['ends_at']),
      placement: _s(m['placement']),
    );

extension PromoCodeMap on PromoCode {
  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'percent_off': percentOff,
        'expires_at': _iso(expiresAt),
        'active': active,
      };
}

PromoCode promoCodeFromMap(Map<String, dynamic> m) => PromoCode(
      id: m['id'] as String,
      code: _s(m['code']),
      percentOff: _d(m['percent_off']),
      expiresAt: _dt(m['expires_at']),
      active: _b(m['active']),
    );

// ===========================================================================
// Bookings & money
// ===========================================================================
extension BookingMap on Booking {
  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_user_id': customerUserId,
        'provider_user_id': providerUserId,
        'service_id': serviceId,
        'type': type.name,
        'status': status.name,
        'scheduled_at': _iso(scheduledAt),
        'address_text': addressText,
        'notes': notes,
        'description': description,
        'attachment_names': attachmentNames,
        'price': price,
        'fee': fee,
        'created_at': _iso(createdAt),
        'updated_at': _iso(updatedAt),
        'ai_summary': aiSummary,
        'cancellation_reason': cancellationReason,
      };
}

Booking bookingFromMap(Map<String, dynamic> m) => Booking(
      id: m['id'] as String,
      customerUserId: _s(m['customer_user_id']),
      providerUserId: _s(m['provider_user_id']),
      serviceId: _s(m['service_id']),
      type: _enumByName(BookingType.values, m['type'], BookingType.instant),
      status:
          _enumByName(BookingStatus.values, m['status'], BookingStatus.confirmed),
      scheduledAt: _dt(m['scheduled_at']),
      addressText: _s(m['address_text']),
      notes: _s(m['notes']),
      description: _s(m['description']),
      attachmentNames: _sl(m['attachment_names']),
      price: _d(m['price']),
      fee: _d(m['fee']),
      createdAt: _dt(m['created_at']),
      updatedAt: _dt(m['updated_at']),
      aiSummary: _sN(m['ai_summary']),
      cancellationReason: _sN(m['cancellation_reason']),
    );

extension BookingMessageMap on BookingMessage {
  Map<String, dynamic> toMap() => {
        'id': id,
        'booking_id': bookingId,
        'text': text,
        'at': _iso(at),
        'by_user_id': byUserId,
      };
}

BookingMessage bookingMessageFromMap(Map<String, dynamic> m) => BookingMessage(
      id: m['id'] as String,
      bookingId: _s(m['booking_id']),
      text: _s(m['text']),
      at: _dt(m['at']),
      byUserId: _sN(m['by_user_id']),
    );

extension QuoteMap on Quote {
  Map<String, dynamic> toMap() => {
        'id': id,
        'booking_id': bookingId,
        'provider_user_id': providerUserId,
        'customer_user_id': customerUserId,
        'status': status.name,
        'amount': amount,
        'scope_of_work': scopeOfWork,
        'estimated_duration': estimatedDuration,
        'created_at': _iso(createdAt),
        'responded_at': respondedAt == null ? null : _iso(respondedAt!),
        'ai_assisted': aiAssisted,
      };
}

Quote quoteFromMap(Map<String, dynamic> m) => Quote(
      id: m['id'] as String,
      bookingId: _s(m['booking_id']),
      providerUserId: _s(m['provider_user_id']),
      customerUserId: _s(m['customer_user_id']),
      status: _enumByName(QuoteStatus.values, m['status'], QuoteStatus.requested),
      amount: _d(m['amount']),
      scopeOfWork: _s(m['scope_of_work']),
      estimatedDuration: _s(m['estimated_duration']),
      createdAt: _dt(m['created_at']),
      respondedAt: _dtN(m['responded_at']),
      aiAssisted: _b(m['ai_assisted']),
    );

extension PaymentMap on Payment {
  Map<String, dynamic> toMap() => {
        'id': id,
        'booking_id': bookingId,
        'customer_user_id': customerUserId,
        'provider_user_id': providerUserId,
        'amount': amount,
        'fee': fee,
        'status': status.name,
        'method': method.name,
        'created_at': _iso(createdAt),
        'promo_code': promoCode,
        'discount': discount,
      };
}

Payment paymentFromMap(Map<String, dynamic> m) => Payment(
      id: m['id'] as String,
      bookingId: _s(m['booking_id']),
      customerUserId: _s(m['customer_user_id']),
      providerUserId: _s(m['provider_user_id']),
      amount: _d(m['amount']),
      fee: _d(m['fee']),
      status: _enumByName(PaymentStatus.values, m['status'], PaymentStatus.pending),
      method: _enumByName(PaymentMethod.values, m['method'], PaymentMethod.card),
      createdAt: _dt(m['created_at']),
      promoCode: _sN(m['promo_code']),
      discount: _d(m['discount']),
    );

extension PayoutMap on Payout {
  Map<String, dynamic> toMap() => {
        'id': id,
        'provider_user_id': providerUserId,
        'amount': amount,
        'status': status.name,
        'created_at': _iso(createdAt),
        'payment_ids': paymentIds,
      };
}

Payout payoutFromMap(Map<String, dynamic> m) => Payout(
      id: m['id'] as String,
      providerUserId: _s(m['provider_user_id']),
      amount: _d(m['amount']),
      status: _enumByName(PayoutStatus.values, m['status'], PayoutStatus.pending),
      createdAt: _dt(m['created_at']),
      paymentIds: _sl(m['payment_ids']),
    );

extension ReviewMap on Review {
  Map<String, dynamic> toMap() => {
        'id': id,
        'booking_id': bookingId,
        'author_user_id': authorUserId,
        'target_user_id': targetUserId,
        'quality': quality,
        'punctuality': punctuality,
        'communication': communication,
        'professionalism': professionalism,
        'value': value,
        'comment': comment,
        'created_at': _iso(createdAt),
        'flagged': flagged,
        'ai_moderation_note': aiModerationNote,
        'provider_reply': providerReply,
      };
}

Review reviewFromMap(Map<String, dynamic> m) => Review(
      id: m['id'] as String,
      bookingId: _s(m['booking_id']),
      authorUserId: _s(m['author_user_id']),
      targetUserId: _s(m['target_user_id']),
      quality: _d(m['quality']),
      punctuality: _d(m['punctuality']),
      communication: _d(m['communication']),
      professionalism: _d(m['professionalism']),
      value: _d(m['value']),
      comment: _s(m['comment']),
      createdAt: _dt(m['created_at']),
      flagged: _b(m['flagged']),
      aiModerationNote: _sN(m['ai_moderation_note']),
      providerReply: _sN(m['provider_reply']),
    );

extension FavoriteMap on Favorite {
  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_user_id': customerUserId,
        'provider_user_id': providerUserId,
        'created_at': _iso(createdAt),
      };
}

Favorite favoriteFromMap(Map<String, dynamic> m) => Favorite(
      id: m['id'] as String,
      customerUserId: _s(m['customer_user_id']),
      providerUserId: _s(m['provider_user_id']),
      createdAt: _dt(m['created_at']),
    );

extension SavedSearchMap on SavedSearch {
  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_user_id': customerUserId,
        'query': query,
        'category_id': categoryId,
        'created_at': _iso(createdAt),
      };
}

SavedSearch savedSearchFromMap(Map<String, dynamic> m) => SavedSearch(
      id: m['id'] as String,
      customerUserId: _s(m['customer_user_id']),
      query: _s(m['query']),
      categoryId: _sN(m['category_id']),
      createdAt: _dt(m['created_at']),
    );

// ===========================================================================
// Messaging & notifications
// ===========================================================================
extension AppNotificationMap on AppNotification {
  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'kind': kind.name,
        'title': title,
        'body': body,
        'at': _iso(at),
        'read': read,
        'route_target': routeTarget,
      };
}

AppNotification appNotificationFromMap(Map<String, dynamic> m) => AppNotification(
      id: m['id'] as String,
      userId: _s(m['user_id']),
      kind: _enumByName(NotificationKind.values, m['kind'], NotificationKind.system),
      title: _s(m['title']),
      body: _s(m['body']),
      at: _dt(m['at']),
      read: _b(m['read']),
      routeTarget: _sN(m['route_target']),
    );

extension ChatThreadMap on ChatThread {
  Map<String, dynamic> toMap() => {
        'id': id,
        'customer_user_id': customerUserId,
        'provider_user_id': providerUserId,
        'booking_id': bookingId,
        'last_message_at': _iso(lastMessageAt),
        'last_message_preview': lastMessagePreview,
      };
}

ChatThread chatThreadFromMap(Map<String, dynamic> m) => ChatThread(
      id: m['id'] as String,
      customerUserId: _s(m['customer_user_id']),
      providerUserId: _s(m['provider_user_id']),
      bookingId: _sN(m['booking_id']),
      lastMessageAt: _dt(m['last_message_at']),
      lastMessagePreview: _s(m['last_message_preview']),
    );

extension ChatMessageMap on ChatMessage {
  Map<String, dynamic> toMap() => {
        'id': id,
        'thread_id': threadId,
        'sender_user_id': senderUserId,
        'text': text,
        'at': _iso(at),
        'read': read,
        'flagged_by_ai': flaggedByAi,
        'ai_flag_reason': aiFlagReason,
      };
}

ChatMessage chatMessageFromMap(Map<String, dynamic> m) => ChatMessage(
      id: m['id'] as String,
      threadId: _s(m['thread_id']),
      senderUserId: _s(m['sender_user_id']),
      text: _s(m['text']),
      at: _dt(m['at']),
      read: _b(m['read']),
      flaggedByAi: _b(m['flagged_by_ai']),
      aiFlagReason: _sN(m['ai_flag_reason']),
    );

// ===========================================================================
// Support, disputes
// ===========================================================================
extension DisputeMap on Dispute {
  Map<String, dynamic> toMap() => {
        'id': id,
        'booking_id': bookingId,
        'opened_by_user_id': openedByUserId,
        'status': status.name,
        'reason': reason,
        'resolution': resolution,
        'created_at': _iso(createdAt),
      };
}

Dispute disputeFromMap(Map<String, dynamic> m) => Dispute(
      id: m['id'] as String,
      bookingId: _s(m['booking_id']),
      openedByUserId: _s(m['opened_by_user_id']),
      status: _enumByName(DisputeStatus.values, m['status'], DisputeStatus.open),
      reason: _s(m['reason']),
      resolution: _sN(m['resolution']),
      createdAt: _dt(m['created_at']),
    );

extension SupportTicketMap on SupportTicket {
  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'subject': subject,
        'body': body,
        'status': status.name,
        'created_at': _iso(createdAt),
        'agent_reply': agentReply,
      };
}

SupportTicket supportTicketFromMap(Map<String, dynamic> m) => SupportTicket(
      id: m['id'] as String,
      userId: _s(m['user_id']),
      subject: _s(m['subject']),
      body: _s(m['body']),
      status: _enumByName(TicketStatus.values, m['status'], TicketStatus.open),
      createdAt: _dt(m['created_at']),
      agentReply: _sN(m['agent_reply']),
    );

// ===========================================================================
// AI
// ===========================================================================
extension AiSuggestionMap on AiSuggestion {
  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'kind': kind.name,
        'title': title,
        'body': body,
        'at': _iso(at),
        'dismissed': dismissed,
        'applied': applied,
        'confidence': confidence,
        'target_id': targetId,
      };
}

AiSuggestion aiSuggestionFromMap(Map<String, dynamic> m) => AiSuggestion(
      id: m['id'] as String,
      userId: _s(m['user_id']),
      kind: _enumByName(
          AiSuggestionKind.values, m['kind'], AiSuggestionKind.providerMatch),
      title: _s(m['title']),
      body: _s(m['body']),
      at: _dt(m['at']),
      dismissed: _b(m['dismissed']),
      applied: _b(m['applied']),
      confidence: _d(m['confidence']),
      targetId: _sN(m['target_id']),
    );

extension AiActivityLogMap on AiActivityLog {
  Map<String, dynamic> toMap() => {
        'id': id,
        'feature': feature,
        'user_id': userId,
        'input': input,
        'output': output,
        'at': _iso(at),
      };
}

AiActivityLog aiActivityLogFromMap(Map<String, dynamic> m) => AiActivityLog(
      id: m['id'] as String,
      feature: _s(m['feature']),
      userId: _sN(m['user_id']),
      input: _s(m['input']),
      output: _s(m['output']),
      at: _dt(m['at']),
    );

extension AiAssistantSessionMap on AiAssistantSession {
  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'started_at': _iso(startedAt),
        'turns': turns
            .map((t) => {
                  'from_user': t.fromUser,
                  'text': t.text,
                  'at': _iso(t.at),
                  'suggested_provider_ids': t.suggestedProviderIds,
                  'suggested_category_id': t.suggestedCategoryId,
                })
            .toList(),
      };
}

AiAssistantSession aiAssistantSessionFromMap(Map<String, dynamic> m) =>
    AiAssistantSession(
      id: m['id'] as String,
      userId: _s(m['user_id']),
      startedAt: _dt(m['started_at']),
      turns: ((m['turns'] as List?) ?? const [])
          .map((e) => e as Map<String, dynamic>)
          .map((t) => AiAssistantTurn(
                fromUser: _b(t['from_user']),
                text: _s(t['text']),
                at: _dt(t['at']),
                suggestedProviderIds: _sl(t['suggested_provider_ids']),
                suggestedCategoryId: _sN(t['suggested_category_id']),
              ))
          .toList(),
    );
