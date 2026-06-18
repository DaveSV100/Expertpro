// One-time seeder: pushes the demo dataset (lib/data/seed_data.dart) into a
// real Supabase project, and creates a matching Supabase Auth login for every
// seeded user so the demo accounts work.
//
// Run AFTER you've executed supabase/schema.sql + supabase/rls.sql, e.g.:
//
//   export SUPABASE_URL=https://YOURPROJECT.supabase.co
//   export SUPABASE_SERVICE_ROLE_KEY=eyJ...   # Dashboard → Settings → API → service_role
//   dart run tool/seed.dart
//
// The service_role key bypasses RLS and can manage auth users. KEEP IT SECRET —
// it is read from the environment and never written to disk or the app bundle.
// Re-running is safe: rows are upserted and existing auth users are reused.

// ignore_for_file: avoid_print

import 'dart:io';

import 'package:supabase/supabase.dart';

import 'package:expertpro/data/mock_database.dart';
import 'package:expertpro/data/serialization.dart';

const _demoPassword = 'demo1234';

Future<void> main() async {
  final url = Platform.environment['SUPABASE_URL'];
  final serviceKey = Platform.environment['SUPABASE_SERVICE_ROLE_KEY'];
  if (url == null || serviceKey == null) {
    stderr.writeln(
        'Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY environment variables first.');
    exit(1);
  }

  final client = SupabaseClient(url, serviceKey);
  final db = MockDatabase.instance; // constructor seeds all collections

  // --------------------------------------------------------------------------
  // 1) Auth users — one per seeded account (so demo logins work).
  // --------------------------------------------------------------------------
  print('Creating auth users…');
  final existing = <String, String>{}; // email -> auth uuid
  for (final au in await client.auth.admin.listUsers()) {
    if (au.email != null) existing[au.email!.toLowerCase()] = au.id;
  }

  final authIdByUserId = <String, String>{};
  for (final u in db.users) {
    var uuid = existing[u.email.toLowerCase()];
    if (uuid == null) {
      final res = await client.auth.admin.createUser(AdminUserAttributes(
        email: u.email,
        password: _demoPassword,
        emailConfirm: true,
      ));
      uuid = res.user!.id;
      print('  + ${u.email}');
    } else {
      print('  = ${u.email} (exists)');
    }
    authIdByUserId[u.id] = uuid;
  }

  // --------------------------------------------------------------------------
  // 2) Table data — inserted in dependency order so foreign keys resolve.
  // --------------------------------------------------------------------------
  Future<void> push(String table, List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) {
      print('  $table: 0 (skipped)');
      return;
    }
    await client.from(table).upsert(rows);
    print('  $table: ${rows.length}');
  }

  List<Map<String, dynamic>> map<T>(List<T> list, Map<String, dynamic> Function(T) f) =>
      list.map(f).toList();

  print('Seeding tables…');
  await push('service_categories', map(db.categories, (e) => e.toMap()));
  await push('service_subcategories', map(db.subcategories, (e) => e.toMap()));

  // users carry the auth_id link discovered above
  await push('users', db.users.map((u) {
    final m = u.toMap();
    final aid = authIdByUserId[u.id];
    if (aid != null) m['auth_id'] = aid;
    return m;
  }).toList());

  await push('customer_profiles', map(db.customerProfiles, (e) => e.toMap()));
  await push('provider_profiles', map(db.providerProfiles, (e) => e.toMap()));
  await push('company_profiles', map(db.companyProfiles, (e) => e.toMap()));
  await push('addresses', map(db.addresses, (e) => e.toMap()));
  await push('verification_requests', map(db.verificationRequests, (e) => e.toMap()));
  await push('admin_actions', map(db.adminActions, (e) => e.toMap()));
  await push('services', map(db.services, (e) => e.toMap()));
  await push('availability_rules', map(db.availabilityRules, (e) => e.toMap()));
  await push('blackout_dates', map(db.blackoutDates, (e) => e.toMap()));
  await push('portfolios', map(db.portfolios, (e) => e.toMap()));
  await push('portfolio_media', map(db.portfolioMedia, (e) => e.toMap()));
  await push('featured_listings', map(db.featuredListings, (e) => e.toMap()));
  await push('promo_codes', map(db.promoCodes, (e) => e.toMap()));
  await push('bookings', map(db.bookings, (e) => e.toMap()));
  await push('booking_messages', map(db.bookingMessages, (e) => e.toMap()));
  await push('quotes', map(db.quotes, (e) => e.toMap()));
  await push('payments', map(db.payments, (e) => e.toMap()));
  await push('payouts', map(db.payouts, (e) => e.toMap()));
  await push('reviews', map(db.reviews, (e) => e.toMap()));
  await push('favorites', map(db.favorites, (e) => e.toMap()));
  await push('saved_searches', map(db.savedSearches, (e) => e.toMap()));
  await push('notifications', map(db.notifications, (e) => e.toMap()));
  await push('chat_threads', map(db.chatThreads, (e) => e.toMap()));
  await push('chat_messages', map(db.chatMessages, (e) => e.toMap()));
  await push('disputes', map(db.disputes, (e) => e.toMap()));
  await push('support_tickets', map(db.supportTickets, (e) => e.toMap()));
  await push('ai_suggestions', map(db.aiSuggestions, (e) => e.toMap()));
  await push('ai_activity_logs', map(db.aiActivityLogs, (e) => e.toMap()));
  await push('ai_assistant_sessions', map(db.aiAssistantSessions, (e) => e.toMap()));

  print('\n✅ Seed complete. Demo logins use password "$_demoPassword".');
  exit(0);
}
