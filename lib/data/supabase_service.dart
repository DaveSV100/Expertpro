import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'mock_database.dart';
import 'serialization.dart';

/// Bridges the in-memory [MockDatabase] cache with a real Supabase/Postgres
/// backend.
///
/// - [loadAll] fills the cache from Postgres at startup (the UI keeps reading
///   the cache synchronously, so no screen changes were needed).
/// - [upsert]/[remove] write changes back. They are intentionally fire-and-
///   forget from the caller's perspective: the local cache is already updated,
///   so the UI stays snappy while persistence happens in the background. Errors
///   are logged rather than thrown so a transient network blip never crashes a
///   user flow.
class SupabaseService {
  SupabaseService(this._db);

  final MockDatabase _db;
  SupabaseClient get _client => Supabase.instance.client;

  /// table name -> (rows -> assign into the matching cache list)
  late final Map<String, void Function(List<Map<String, dynamic>>)> _loaders = {
    'service_categories': (r) => _fill(_db.categories, r, serviceCategoryFromMap),
    'service_subcategories': (r) =>
        _fill(_db.subcategories, r, serviceSubcategoryFromMap),
    'users': (r) => _fill(_db.users, r, appUserFromMap),
    'addresses': (r) => _fill(_db.addresses, r, addressFromMap),
    'customer_profiles': (r) =>
        _fill(_db.customerProfiles, r, customerProfileFromMap),
    'provider_profiles': (r) =>
        _fill(_db.providerProfiles, r, providerProfileFromMap),
    'company_profiles': (r) =>
        _fill(_db.companyProfiles, r, companyProfileFromMap),
    'verification_requests': (r) =>
        _fill(_db.verificationRequests, r, verificationRequestFromMap),
    'admin_actions': (r) => _fill(_db.adminActions, r, adminActionFromMap),
    'services': (r) => _fill(_db.services, r, serviceFromMap),
    'availability_rules': (r) =>
        _fill(_db.availabilityRules, r, availabilityRuleFromMap),
    'blackout_dates': (r) => _fill(_db.blackoutDates, r, blackoutDateFromMap),
    'portfolios': (r) => _fill(_db.portfolios, r, portfolioFromMap),
    'portfolio_media': (r) => _fill(_db.portfolioMedia, r, portfolioMediaFromMap),
    'featured_listings': (r) =>
        _fill(_db.featuredListings, r, featuredListingFromMap),
    'promo_codes': (r) => _fill(_db.promoCodes, r, promoCodeFromMap),
    'bookings': (r) => _fill(_db.bookings, r, bookingFromMap),
    'booking_messages': (r) =>
        _fill(_db.bookingMessages, r, bookingMessageFromMap),
    'quotes': (r) => _fill(_db.quotes, r, quoteFromMap),
    'payments': (r) => _fill(_db.payments, r, paymentFromMap),
    'payouts': (r) => _fill(_db.payouts, r, payoutFromMap),
    'reviews': (r) => _fill(_db.reviews, r, reviewFromMap),
    'favorites': (r) => _fill(_db.favorites, r, favoriteFromMap),
    'saved_searches': (r) => _fill(_db.savedSearches, r, savedSearchFromMap),
    'notifications': (r) => _fill(_db.notifications, r, appNotificationFromMap),
    'chat_threads': (r) => _fill(_db.chatThreads, r, chatThreadFromMap),
    'chat_messages': (r) => _fill(_db.chatMessages, r, chatMessageFromMap),
    'disputes': (r) => _fill(_db.disputes, r, disputeFromMap),
    'support_tickets': (r) => _fill(_db.supportTickets, r, supportTicketFromMap),
    'ai_suggestions': (r) => _fill(_db.aiSuggestions, r, aiSuggestionFromMap),
    'ai_activity_logs': (r) => _fill(_db.aiActivityLogs, r, aiActivityLogFromMap),
    'ai_assistant_sessions': (r) =>
        _fill(_db.aiAssistantSessions, r, aiAssistantSessionFromMap),
  };

  void _fill<T>(List<T> target, List<Map<String, dynamic>> rows,
      T Function(Map<String, dynamic>) parse) {
    target
      ..clear()
      ..addAll(rows.map(parse));
  }

  /// Fetch every table into the cache. Tables load in parallel; on any failure
  /// we rethrow so the caller can fall back to the seeded mock data.
  Future<void> loadAll() async {
    _db.clear();
    await Future.wait(_loaders.entries.map((entry) async {
      final rows = await _client.from(entry.key).select();
      entry.value(List<Map<String, dynamic>>.from(rows));
    }));
    _syncIdCounter();
  }

  /// Push every locally-loaded id's numeric suffix into the id generator so new
  /// records never collide with existing ones.
  void _syncIdCounter() {
    var maxN = 0;
    final re = RegExp(r'-(\d+)$');
    void scan(Iterable<String> ids) {
      for (final id in ids) {
        final m = re.firstMatch(id);
        if (m != null) {
          final n = int.tryParse(m.group(1)!) ?? 0;
          if (n > maxN) maxN = n;
        }
      }
    }

    scan(_db.users.map((e) => e.id));
    scan(_db.bookings.map((e) => e.id));
    scan(_db.services.map((e) => e.id));
    scan(_db.payments.map((e) => e.id));
    scan(_db.chatMessages.map((e) => e.id));
    scan(_db.notifications.map((e) => e.id));
    _db.bumpCounterAbove(maxN);
  }

  // --------------------------------------------------------------------------
  // Write-through (fire-and-forget; cache is already updated by the caller)
  // --------------------------------------------------------------------------
  void upsert(String table, Map<String, dynamic> row) {
    unawaited(_client.from(table).upsert(row).then((_) {}, onError: (e, st) {
      debugPrint('[supabase] upsert into $table failed: $e');
    }));
  }

  void remove(String table, String id) {
    unawaited(
        _client.from(table).delete().eq('id', id).then((_) {}, onError: (e, st) {
      debugPrint('[supabase] delete from $table ($id) failed: $e');
    }));
  }
}
