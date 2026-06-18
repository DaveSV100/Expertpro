import 'package:expertpro/models/models.dart';
import 'package:expertpro/main.dart';
import 'package:expertpro/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots to splash then welcome', (WidgetTester tester) async {
    await tester.pumpWidget(ExpertProApp(appState: AppState()));
    expect(find.text('ExpertPro'), findsOneWidget);
    expect(find.text('Hire trusted pros, fast.'), findsOneWidget);
    // Let the splash timer fire and navigate to the welcome carousel.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Find the right pro in minutes'), findsOneWidget);
  });

  test('Seed data populates all core collections', () {
    final app = AppState();
    final db = app.repo.db;
    expect(db.users.length, greaterThan(10));
    expect(db.categories.length, 10);
    expect(db.services.length, greaterThanOrEqualTo(20));
    expect(db.bookings.length, greaterThanOrEqualTo(10));
    expect(db.reviews, isNotEmpty);
    expect(db.payments, isNotEmpty);
    expect(db.chatThreads, isNotEmpty);
    expect(db.notifications, isNotEmpty);
    expect(db.portfolioMedia, isNotEmpty);
    expect(db.availabilityRules, isNotEmpty);
    expect(db.aiSuggestions, isNotEmpty);
    expect(db.quotes, isNotEmpty);
  });

  test('Auth: demo login works and wrong password fails', () async {
    final app = AppState();
    expect(await app.auth.signIn('maria@demo.com', 'wrong'), isNotNull);
    expect(await app.auth.signIn('maria@demo.com', 'demo1234'), isNull);
    expect(app.me?.name, 'Maria González');
  });

  test('AI: semantic search maps natural language to the right category', () {
    final app = AppState();
    final results = app.ai.semanticSearch('water stain spreading on ceiling');
    expect(results, isNotEmpty);
    expect(results.first.categoryIds, contains('cat-plumbing'));

    final wifi = app.ai.semanticSearch('internet keeps dropping upstairs');
    expect(wifi.first.categoryIds, contains('cat-it'));
  });

  test('AI: moderation flags abusive content', () {
    final app = AppState();
    expect(app.ai.moderate('This was a total scam!!').flagged, isTrue);
    expect(app.ai.moderate('Great service, very professional.').flagged,
        isFalse);
  });

  test('Reviews: adding a review updates the running aggregate, not a recount',
      () {
    final app = AppState();
    final carlos =
        app.repo.providerProfile('prov-1')!; // seeded: 4.9★, 214 reviews
    final countBefore = carlos.reviewCount;
    final ratingBefore = carlos.rating;
    expect(countBefore, greaterThan(100),
        reason: 'seed represents full review history');

    app.submitReview(Review(
      id: app.repo.db.nextId('rv'),
      bookingId: 'bk-1',
      authorUserId: 'cust-2',
      targetUserId: 'prov-1',
      quality: 5,
      punctuality: 5,
      communication: 5,
      professionalism: 5,
      value: 5,
      comment: 'Outstanding work, fixed it fast and left everything clean.',
      createdAt: DateTime.now(),
    ));

    // Count increments by exactly one (regression: it used to collapse the
    // 214-review history down to the handful of in-memory sample reviews).
    expect(carlos.reviewCount, countBefore + 1);
    // Rating stays near the prior value rather than being recomputed from
    // only the sample reviews.
    expect((carlos.rating - ratingBefore).abs(), lessThan(0.05));
    expect(carlos.rating, lessThanOrEqualTo(5.0));
  });

  test('Reviews: an abusive review is flagged and withheld from aggregate', () {
    final app = AppState();
    final sparkle = app.repo.providerProfile('comp-2')!;
    final countBefore = sparkle.reviewCount;
    app.submitReview(Review(
      id: app.repo.db.nextId('rv'),
      bookingId: 'bk-9',
      authorUserId: 'cust-4',
      targetUserId: 'comp-2',
      quality: 1,
      punctuality: 1,
      communication: 1,
      professionalism: 1,
      value: 1,
      comment: 'This company is a total scam, absolute garbage people!',
      createdAt: DateTime.now(),
    ));
    expect(app.repo.db.reviews.last.flagged, isTrue);
    expect(sparkle.reviewCount, countBefore,
        reason: 'flagged reviews must not move the public rating');
  });
}
