import '../models/models.dart';
import 'seed_data.dart';

/// In-memory database simulating the backend collections.
///
/// Every repository reads/writes through this singleton, so swapping in a
/// real backend (Firebase, Supabase, REST) only requires re-implementing the
/// repository layer — screens and state stay untouched.
class MockDatabase {
  MockDatabase._() {
    SeedData.populate(this);
  }

  static final MockDatabase instance = MockDatabase._();

  final List<AppUser> users = [];
  final List<CustomerProfile> customerProfiles = [];
  final List<ProviderProfile> providerProfiles = [];
  final List<CompanyProfile> companyProfiles = [];
  final List<ServiceCategory> categories = [];
  final List<ServiceSubcategory> subcategories = [];
  final List<Service> services = [];
  final List<Booking> bookings = [];
  final List<BookingMessage> bookingMessages = [];
  final List<ChatThread> chatThreads = [];
  final List<ChatMessage> chatMessages = [];
  final List<Quote> quotes = [];
  final List<Payment> payments = [];
  final List<Payout> payouts = [];
  final List<Review> reviews = [];
  final List<Favorite> favorites = [];
  final List<SavedSearch> savedSearches = [];
  final List<AppNotification> notifications = [];
  final List<AvailabilityRule> availabilityRules = [];
  final List<BlackoutDate> blackoutDates = [];
  final List<Portfolio> portfolios = [];
  final List<PortfolioMedia> portfolioMedia = [];
  final List<Dispute> disputes = [];
  final List<SupportTicket> supportTickets = [];
  final List<VerificationRequest> verificationRequests = [];
  final List<FeaturedListing> featuredListings = [];
  final List<PromoCode> promoCodes = [];
  final List<Address> addresses = [];
  final List<AdminAction> adminActions = [];
  final List<AiActivityLog> aiActivityLogs = [];
  final List<AiSuggestion> aiSuggestions = [];
  final List<AiAssistantSession> aiAssistantSessions = [];

  int _idCounter = 1000;
  String nextId(String prefix) => '$prefix-${_idCounter++}';

  /// All collections, in a stable order — used to clear/iterate generically.
  List<List<Object>> get _allLists => [
        users, customerProfiles, providerProfiles, companyProfiles, categories,
        subcategories, services, bookings, bookingMessages, chatThreads,
        chatMessages, quotes, payments, payouts, reviews, favorites,
        savedSearches, notifications, availabilityRules, blackoutDates,
        portfolios, portfolioMedia, disputes, supportTickets,
        verificationRequests, featuredListings, promoCodes, addresses,
        adminActions, aiActivityLogs, aiSuggestions, aiAssistantSessions,
      ];

  /// Empty every collection (used when switching to a real backend, where the
  /// cache is filled from Supabase instead of the local seed).
  void clear() {
    for (final list in _allLists) {
      list.clear();
    }
  }

  /// Ensure freshly generated ids never collide with ids loaded from the
  /// backend by pushing the counter above the highest numeric suffix seen.
  void bumpCounterAbove(int n) {
    if (n >= _idCounter) _idCounter = n + 1;
  }
}
