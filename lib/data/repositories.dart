import '../models/models.dart';
import 'mock_database.dart';
import 'serialization.dart';
import 'supabase_service.dart';

/// Repository layer over [MockDatabase], with optional write-through to a real
/// Supabase backend. The in-memory [MockDatabase] acts as a read cache (so the
/// UI keeps reading synchronously); when [_sync] is present every mutation is
/// also persisted to Postgres.
class Repositories {
  Repositories({MockDatabase? db, SupabaseService? sync})
      : _db = db ?? MockDatabase.instance,
        _sync = sync;

  final MockDatabase _db;
  final SupabaseService? _sync;
  MockDatabase get db => _db;

  /// Persist a single row to [table] (no-op in mock mode).
  void persist(String table, Map<String, dynamic> row) =>
      _sync?.upsert(table, row);

  /// Delete a row by id from [table] (no-op in mock mode).
  void purge(String table, String id) => _sync?.remove(table, id);

  // ---------------- Users & profiles ----------------
  AppUser? userById(String id) =>
      _db.users.where((u) => u.id == id).firstOrNull;

  AppUser? userByEmail(String email) => _db.users
      .where((u) => u.email.toLowerCase() == email.toLowerCase())
      .firstOrNull;

  ProviderProfile? providerProfile(String userId) =>
      _db.providerProfiles.where((p) => p.userId == userId).firstOrNull;

  CompanyProfile? companyProfile(String userId) =>
      _db.companyProfiles.where((p) => p.userId == userId).firstOrNull;

  CustomerProfile? customerProfile(String userId) =>
      _db.customerProfiles.where((p) => p.userId == userId).firstOrNull;

  List<Address> addressesFor(String userId) =>
      _db.addresses.where((a) => a.userId == userId).toList();

  /// All provider-like accounts (individual providers + companies) that have
  /// a provider profile and are not suspended.
  List<ProviderProfile> allProviders() => _db.providerProfiles
      .where((p) => userById(p.userId)?.suspended == false)
      .toList();

  // ---------------- Catalog ----------------
  List<ServiceCategory> categories() => List.unmodifiable(_db.categories);

  ServiceCategory? categoryById(String? id) =>
      _db.categories.where((c) => c.id == id).firstOrNull;

  List<ServiceSubcategory> subcategoriesOf(String categoryId) =>
      _db.subcategories.where((s) => s.categoryId == categoryId).toList();

  List<Service> servicesByProvider(String providerUserId) => _db.services
      .where((s) => s.providerUserId == providerUserId && s.active)
      .toList();

  Service? serviceById(String id) =>
      _db.services.where((s) => s.id == id).firstOrNull;

  List<ProviderProfile> providersInCategory(String categoryId) =>
      allProviders().where((p) => p.categoryIds.contains(categoryId)).toList();

  List<ProviderProfile> featuredProviders() {
    final featuredIds = _db.featuredListings
        .where((f) => f.isActive)
        .map((f) => f.providerUserId)
        .toSet();
    return allProviders()
        .where((p) => featuredIds.contains(p.userId) || p.featured)
        .toList();
  }

  // ---------------- Bookings ----------------
  List<Booking> bookingsForCustomer(String userId) =>
      _db.bookings.where((b) => b.customerUserId == userId).toList()
        ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

  List<Booking> bookingsForProvider(String userId) =>
      _db.bookings.where((b) => b.providerUserId == userId).toList()
        ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

  Booking? bookingById(String id) =>
      _db.bookings.where((b) => b.id == id).firstOrNull;

  List<BookingMessage> timelineFor(String bookingId) =>
      _db.bookingMessages.where((m) => m.bookingId == bookingId).toList()
        ..sort((a, b) => a.at.compareTo(b.at));

  Booking createBooking({
    required String customerUserId,
    required String providerUserId,
    required String serviceId,
    required BookingType type,
    required DateTime scheduledAt,
    required String addressText,
    required String description,
    String notes = '',
    List<String> attachmentNames = const [],
    required double price,
    String? aiSummary,
  }) {
    final booking = Booking(
      id: _db.nextId('bk'),
      customerUserId: customerUserId,
      providerUserId: providerUserId,
      serviceId: serviceId,
      type: type,
      status: type == BookingType.instant
          ? BookingStatus.confirmed
          : BookingStatus.pendingQuote,
      scheduledAt: scheduledAt,
      addressText: addressText,
      description: description,
      notes: notes,
      attachmentNames: attachmentNames,
      price: price,
      fee: price * 0.10,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      aiSummary: aiSummary,
    );
    _db.bookings.add(booking);
    persist('bookings', booking.toMap());
    addTimelineEvent(booking.id,
        type == BookingType.instant ? 'Booking created and confirmed' : 'Quote requested');
    if (type == BookingType.quote) {
      final quote = Quote(
        id: _db.nextId('qt'),
        bookingId: booking.id,
        providerUserId: providerUserId,
        customerUserId: customerUserId,
        status: QuoteStatus.requested,
        amount: 0,
        scopeOfWork: '',
        createdAt: DateTime.now(),
      );
      _db.quotes.add(quote);
      persist('quotes', quote.toMap());
    }
    return booking;
  }

  void addTimelineEvent(String bookingId, String text, {String? byUserId}) {
    final msg = BookingMessage(
      id: _db.nextId('bm'),
      bookingId: bookingId,
      text: text,
      at: DateTime.now(),
      byUserId: byUserId,
    );
    _db.bookingMessages.add(msg);
    persist('booking_messages', msg.toMap());
  }

  void updateBookingStatus(Booking booking, BookingStatus status,
      {String? byUserId, String? reason}) {
    booking.status = status;
    booking.updatedAt = DateTime.now();
    if (reason != null) booking.cancellationReason = reason;
    persist('bookings', booking.toMap());
    addTimelineEvent(booking.id, 'Status changed to ${status.label}',
        byUserId: byUserId);
  }

  // ---------------- Quotes ----------------
  List<Quote> quotesForProvider(String userId) =>
      _db.quotes.where((q) => q.providerUserId == userId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Quote? quoteForBooking(String bookingId) =>
      _db.quotes.where((q) => q.bookingId == bookingId).lastOrNull;

  void sendQuote(Quote quote,
      {required double amount,
      required String scope,
      String duration = '',
      bool aiAssisted = false}) {
    quote.status = QuoteStatus.sent;
    quote.amount = amount;
    quote.scopeOfWork = scope;
    quote.aiAssisted = aiAssisted;
    persist('quotes', quote.toMap());
    final booking = bookingById(quote.bookingId);
    if (booking != null) {
      booking.status = BookingStatus.quoted;
      booking.price = amount;
      booking.fee = amount * 0.10;
      booking.updatedAt = DateTime.now();
      persist('bookings', booking.toMap());
      addTimelineEvent(booking.id,
          'Quote sent: \$${amount.toStringAsFixed(0)}',
          byUserId: quote.providerUserId);
      notify(booking.customerUserId, NotificationKind.booking, 'Quote received',
          'You received a \$${amount.toStringAsFixed(0)} quote.',
          routeTarget: '/bookings/${booking.id}');
    }
  }

  // ---------------- Payments ----------------
  List<Payment> paymentsForUser(String userId) => _db.payments
      .where((p) => p.customerUserId == userId || p.providerUserId == userId)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Payment recordPayment({
    required Booking booking,
    required PaymentMethod method,
    String? promoCode,
    double discount = 0,
  }) {
    final payment = Payment(
      id: _db.nextId('pay'),
      bookingId: booking.id,
      customerUserId: booking.customerUserId,
      providerUserId: booking.providerUserId,
      amount: booking.price,
      fee: booking.fee,
      status: PaymentStatus.held,
      method: method,
      createdAt: DateTime.now(),
      promoCode: promoCode,
      discount: discount,
    );
    _db.payments.add(payment);
    persist('payments', payment.toMap());
    addTimelineEvent(booking.id,
        'Payment of \$${payment.total.toStringAsFixed(2)} secured in escrow');
    return payment;
  }

  PromoCode? validPromo(String code) => _db.promoCodes
      .where((p) =>
          p.code.toLowerCase() == code.trim().toLowerCase() &&
          p.active &&
          p.expiresAt.isAfter(DateTime.now()))
      .firstOrNull;

  List<Payout> payoutsForProvider(String userId) =>
      _db.payouts.where((p) => p.providerUserId == userId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  // ---------------- Reviews ----------------
  List<Review> reviewsForTarget(String userId) =>
      _db.reviews.where((r) => r.targetUserId == userId && !r.flagged).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Review> reviewsByAuthor(String userId) =>
      _db.reviews.where((r) => r.authorUserId == userId).toList();

  bool hasReviewed(String bookingId, String authorUserId) => _db.reviews
      .any((r) => r.bookingId == bookingId && r.authorUserId == authorUserId);

  void addReview(Review review) {
    _db.reviews.add(review);
    persist('reviews', review.toMap());
    final profile = providerProfile(review.targetUserId);
    if (profile != null && !review.flagged) {
      // Update the running aggregate. We can't recompute from the in-memory
      // review list because the seeded counts represent full history, not the
      // handful of sample reviews actually stored — recomputing would collapse
      // a 167-review provider down to 1.
      final previousTotal = profile.rating * profile.reviewCount;
      profile.reviewCount += 1;
      profile.rating = (previousTotal + review.overall) / profile.reviewCount;
      persist('provider_profiles', profile.toMap());
    }
  }

  // ---------------- Favorites ----------------
  List<Favorite> favoritesFor(String userId) =>
      _db.favorites.where((f) => f.customerUserId == userId).toList();

  bool isFavorite(String customerUserId, String providerUserId) => _db.favorites
      .any((f) =>
          f.customerUserId == customerUserId &&
          f.providerUserId == providerUserId);

  void toggleFavorite(String customerUserId, String providerUserId) {
    final existing = _db.favorites
        .where((f) =>
            f.customerUserId == customerUserId &&
            f.providerUserId == providerUserId)
        .firstOrNull;
    if (existing != null) {
      _db.favorites.remove(existing);
      purge('favorites', existing.id);
    } else {
      final fav = Favorite(
        id: _db.nextId('fav'),
        customerUserId: customerUserId,
        providerUserId: providerUserId,
        createdAt: DateTime.now(),
      );
      _db.favorites.add(fav);
      persist('favorites', fav.toMap());
    }
  }

  // ---------------- Chat ----------------
  List<ChatThread> threadsFor(String userId) => _db.chatThreads
      .where((t) => t.customerUserId == userId || t.providerUserId == userId)
      .toList()
    ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));

  ChatThread? threadById(String id) =>
      _db.chatThreads.where((t) => t.id == id).firstOrNull;

  ChatThread threadBetween(String customerUserId, String providerUserId,
      {String? bookingId}) {
    final existing = _db.chatThreads
        .where((t) =>
            t.customerUserId == customerUserId &&
            t.providerUserId == providerUserId)
        .firstOrNull;
    if (existing != null) return existing;
    final thread = ChatThread(
      id: _db.nextId('ct'),
      customerUserId: customerUserId,
      providerUserId: providerUserId,
      bookingId: bookingId,
      lastMessageAt: DateTime.now(),
    );
    _db.chatThreads.add(thread);
    persist('chat_threads', thread.toMap());
    return thread;
  }

  List<ChatMessage> messagesIn(String threadId) =>
      _db.chatMessages.where((m) => m.threadId == threadId).toList()
        ..sort((a, b) => a.at.compareTo(b.at));

  ChatMessage sendMessage(ChatThread thread, String senderUserId, String text,
      {bool flagged = false, String? flagReason}) {
    final msg = ChatMessage(
      id: _db.nextId('cm'),
      threadId: thread.id,
      senderUserId: senderUserId,
      text: text,
      at: DateTime.now(),
      flaggedByAi: flagged,
      aiFlagReason: flagReason,
    );
    _db.chatMessages.add(msg);
    persist('chat_messages', msg.toMap());
    thread.lastMessageAt = msg.at;
    thread.lastMessagePreview = text;
    persist('chat_threads', thread.toMap());
    return msg;
  }

  int unreadCount(String userId) => _db.chatMessages
      .where((m) => !m.read && m.senderUserId != userId)
      .where((m) {
        final t = threadById(m.threadId);
        return t != null &&
            (t.customerUserId == userId || t.providerUserId == userId);
      })
      .length;

  // ---------------- Notifications ----------------
  List<AppNotification> notificationsFor(String userId) =>
      _db.notifications.where((n) => n.userId == userId).toList()
        ..sort((a, b) => b.at.compareTo(a.at));

  void notify(String userId, NotificationKind kind, String title, String body,
      {String? routeTarget}) {
    final n = AppNotification(
      id: _db.nextId('nt'),
      userId: userId,
      kind: kind,
      title: title,
      body: body,
      at: DateTime.now(),
      routeTarget: routeTarget,
    );
    _db.notifications.add(n);
    persist('notifications', n.toMap());
  }

  // ---------------- Availability ----------------
  List<AvailabilityRule> availabilityFor(String providerUserId) =>
      _db.availabilityRules
          .where((a) => a.providerUserId == providerUserId)
          .toList()
        ..sort((a, b) => a.weekday.compareTo(b.weekday));

  List<BlackoutDate> blackoutsFor(String providerUserId) => _db.blackoutDates
      .where((b) => b.providerUserId == providerUserId)
      .toList();

  bool isAvailableOn(String providerUserId, DateTime date) {
    final blackout = blackoutsFor(providerUserId).any((b) =>
        b.date.year == date.year &&
        b.date.month == date.month &&
        b.date.day == date.day);
    if (blackout) return false;
    final rule = availabilityFor(providerUserId)
        .where((r) => r.weekday == date.weekday && r.enabled)
        .firstOrNull;
    return rule != null;
  }

  // ---------------- Portfolio ----------------
  List<Portfolio> portfoliosFor(String providerUserId) =>
      _db.portfolios.where((p) => p.providerUserId == providerUserId).toList();

  List<PortfolioMedia> mediaFor(String portfolioId) =>
      _db.portfolioMedia.where((m) => m.portfolioId == portfolioId).toList();

  List<PortfolioMedia> allMediaForProvider(String providerUserId) =>
      portfoliosFor(providerUserId).expand((p) => mediaFor(p.id)).toList();

  // ---------------- Support, disputes, verification ----------------
  List<Dispute> disputesFor(String userId) => _db.disputes.where((d) {
        final b = bookingById(d.bookingId);
        return d.openedByUserId == userId ||
            b?.providerUserId == userId ||
            b?.customerUserId == userId;
      }).toList();

  List<SupportTicket> ticketsFor(String userId) =>
      _db.supportTickets.where((t) => t.userId == userId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  VerificationRequest? verificationFor(String providerUserId) =>
      _db.verificationRequests
          .where((v) => v.providerUserId == providerUserId)
          .lastOrNull;

  // ---------------- AI collections ----------------
  List<AiSuggestion> suggestionsFor(String userId) => _db.aiSuggestions
      .where((s) => s.userId == userId && !s.dismissed)
      .toList()
    ..sort((a, b) => b.at.compareTo(a.at));

  void logAi(String feature, String input, String output, {String? userId}) {
    final log = AiActivityLog(
      id: _db.nextId('ail'),
      feature: feature,
      userId: userId,
      input: input,
      output: output,
      at: DateTime.now(),
    );
    _db.aiActivityLogs.add(log);
    persist('ai_activity_logs', log.toMap());
  }
}
