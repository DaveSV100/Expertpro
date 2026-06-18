/// Shared enums used across the ExpertPro data model.
library;

enum UserRole { customer, provider, company, admin }

enum BookingStatus {
  pendingQuote,
  quoted,
  pendingConfirmation,
  confirmed,
  inProgress,
  completed,
  cancelled,
  disputed,
}

enum BookingType { instant, quote }

enum PaymentStatus { pending, held, released, refunded, failed }

enum PaymentMethod { card, applePay, googlePay, paypal, cash }

enum PayoutStatus { pending, processing, paid }

enum QuoteStatus { requested, sent, accepted, declined, expired }

enum DisputeStatus { open, underReview, resolved, escalated }

enum TicketStatus { open, inProgress, resolved, closed }

enum VerificationStatus { unverified, pending, verified, rejected }

enum NotificationKind {
  booking,
  message,
  payment,
  review,
  promo,
  system,
  reminder,
  ai,
}

enum MediaType { image, video, document }

enum AiSuggestionKind {
  providerMatch,
  profileImprovement,
  pricing,
  quoteDraft,
  responseDraft,
  serviceSummary,
  riskSignal,
  moderation,
  tagging,
}

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.customer => 'Customer',
        UserRole.provider => 'Provider',
        UserRole.company => 'Company',
        UserRole.admin => 'Admin',
      };
}

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
        BookingStatus.pendingQuote => 'Quote Requested',
        BookingStatus.quoted => 'Quote Received',
        BookingStatus.pendingConfirmation => 'Pending Confirmation',
        BookingStatus.confirmed => 'Confirmed',
        BookingStatus.inProgress => 'In Progress',
        BookingStatus.completed => 'Completed',
        BookingStatus.cancelled => 'Cancelled',
        BookingStatus.disputed => 'Disputed',
      };

  bool get isActive =>
      this == BookingStatus.confirmed ||
      this == BookingStatus.inProgress ||
      this == BookingStatus.pendingConfirmation;
}
