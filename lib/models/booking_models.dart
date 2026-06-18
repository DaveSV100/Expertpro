import 'enums.dart';

/// Collection: bookings
class Booking {
  final String id;
  final String customerUserId;
  final String providerUserId;
  final String serviceId;
  final BookingType type;
  BookingStatus status;
  DateTime scheduledAt;
  final String addressText;
  String notes;
  String description;
  List<String> attachmentNames;
  double price;
  double fee; // marketplace fee
  final DateTime createdAt;
  DateTime updatedAt;
  String? aiSummary;
  String? cancellationReason;

  Booking({
    required this.id,
    required this.customerUserId,
    required this.providerUserId,
    required this.serviceId,
    required this.type,
    required this.status,
    required this.scheduledAt,
    required this.addressText,
    this.notes = '',
    this.description = '',
    this.attachmentNames = const [],
    required this.price,
    this.fee = 0,
    required this.createdAt,
    required this.updatedAt,
    this.aiSummary,
    this.cancellationReason,
  });

  double get total => price + fee;
}

/// Collection: booking_messages — status/timeline events on a booking.
class BookingMessage {
  final String id;
  final String bookingId;
  final String text;
  final DateTime at;
  final String? byUserId;

  BookingMessage({
    required this.id,
    required this.bookingId,
    required this.text,
    required this.at,
    this.byUserId,
  });
}

/// Collection: quotes
class Quote {
  final String id;
  final String bookingId;
  final String providerUserId;
  final String customerUserId;
  QuoteStatus status;
  double amount;
  String scopeOfWork;
  String estimatedDuration;
  final DateTime createdAt;
  DateTime? respondedAt;
  bool aiAssisted;

  Quote({
    required this.id,
    required this.bookingId,
    required this.providerUserId,
    required this.customerUserId,
    required this.status,
    required this.amount,
    required this.scopeOfWork,
    this.estimatedDuration = '',
    required this.createdAt,
    this.respondedAt,
    this.aiAssisted = false,
  });
}

/// Collection: payments
class Payment {
  final String id;
  final String bookingId;
  final String customerUserId;
  final String providerUserId;
  final double amount;
  final double fee;
  PaymentStatus status;
  final PaymentMethod method;
  final DateTime createdAt;
  final String? promoCode;
  final double discount;

  Payment({
    required this.id,
    required this.bookingId,
    required this.customerUserId,
    required this.providerUserId,
    required this.amount,
    required this.fee,
    required this.status,
    required this.method,
    required this.createdAt,
    this.promoCode,
    this.discount = 0,
  });

  double get total => amount + fee - discount;
}

/// Collection: payouts
class Payout {
  final String id;
  final String providerUserId;
  final double amount;
  PayoutStatus status;
  final DateTime createdAt;
  final List<String> paymentIds;

  Payout({
    required this.id,
    required this.providerUserId,
    required this.amount,
    required this.status,
    required this.createdAt,
    this.paymentIds = const [],
  });
}

/// Collections: reviews + ratings (rating dimensions embedded).
class Review {
  final String id;
  final String bookingId;
  final String authorUserId;
  final String targetUserId; // provider or customer being reviewed
  final double quality;
  final double punctuality;
  final double communication;
  final double professionalism;
  final double value;
  final String comment;
  final DateTime createdAt;
  bool flagged;
  String? aiModerationNote;
  String? providerReply;

  Review({
    required this.id,
    required this.bookingId,
    required this.authorUserId,
    required this.targetUserId,
    required this.quality,
    required this.punctuality,
    required this.communication,
    required this.professionalism,
    required this.value,
    required this.comment,
    required this.createdAt,
    this.flagged = false,
    this.aiModerationNote,
    this.providerReply,
  });

  double get overall =>
      (quality + punctuality + communication + professionalism + value) / 5.0;
}

/// Collection: favorites
class Favorite {
  final String id;
  final String customerUserId;
  final String providerUserId;
  final DateTime createdAt;

  Favorite({
    required this.id,
    required this.customerUserId,
    required this.providerUserId,
    required this.createdAt,
  });
}

class SavedSearch {
  final String id;
  final String customerUserId;
  final String query;
  final String? categoryId;
  final DateTime createdAt;

  SavedSearch({
    required this.id,
    required this.customerUserId,
    required this.query,
    this.categoryId,
    required this.createdAt,
  });
}

/// Collection: disputes
class Dispute {
  final String id;
  final String bookingId;
  final String openedByUserId;
  DisputeStatus status;
  final String reason;
  String? resolution;
  final DateTime createdAt;

  Dispute({
    required this.id,
    required this.bookingId,
    required this.openedByUserId,
    required this.status,
    required this.reason,
    this.resolution,
    required this.createdAt,
  });
}

/// Collection: support_tickets
class SupportTicket {
  final String id;
  final String userId;
  final String subject;
  final String body;
  TicketStatus status;
  final DateTime createdAt;
  String? agentReply;

  SupportTicket({
    required this.id,
    required this.userId,
    required this.subject,
    required this.body,
    required this.status,
    required this.createdAt,
    this.agentReply,
  });
}
