// End-to-end UI flow suite covering every major function of the app.
// Registered from both `test/e2e_flows_test.dart` (fast, headless) and
// `integration_test/app_test.dart` (runs on a real device/simulator).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expertpro/data/mock_database.dart';
import 'package:expertpro/main.dart';
import 'package:expertpro/models/models.dart';
import 'package:expertpro/state/app_state.dart';

final db = MockDatabase.instance;

/// When true (headless widget-test mode), force an iPhone-sized surface so
/// the mobile layout (bottom navigation bar) is exercised. On a real device
/// or simulator the natural metrics are used.
bool _simulatePhoneSurface = false;

Future<void> pumpApp(WidgetTester tester) async {
  if (_simulatePhoneSurface) {
    tester.view.physicalSize = const Size(1206, 2622); // iPhone 17 Pro
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  // Fully tear down any previous app first: ExpertProApp reuses its State
  // (and its `late final` router) across pumpWidget calls of the same type,
  // so without this the old router would linger. A different widget type
  // forces a clean remount with a fresh router at /splash.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(ExpertProApp(appState: AppState()));
  // Let the splash timer (1400ms) fire, then settle on the welcome screen.
  await tester.pump(const Duration(milliseconds: 1600));
  await tester.pumpAndSettle();
  expect(find.text('Find the right pro in minutes'), findsOneWidget);
}

Future<void> goToLogin(WidgetTester tester) async {
  await tester.tap(find.text('I already have an account'));
  await tester.pumpAndSettle();
  expect(find.text('Welcome back'), findsOneWidget);
}

Future<void> loginWithChip(WidgetTester tester, String chipLabel) async {
  await pumpApp(tester);
  await goToLogin(tester);
  await tester.tap(find.text(chipLabel));
  await tester.pumpAndSettle();
}

Future<void> loginManual(
    WidgetTester tester, String email, String password) async {
  await pumpApp(tester);
  await goToLogin(tester);
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
  await tester.pumpAndSettle();
}

/// Brings [finder] into view, scrolling the primary scrollable if needed.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  // Note: check the base finder, not `finder.first` — calling `.evaluate()`
  // on a `.first` finder over an empty match throws "Bad state: No element".
  if (finder.evaluate().isNotEmpty) {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    return;
  }
  // Pass the base finder, not `finder.first`: dragUntilVisible calls
  // `.evaluate()` on it each step, which throws on a `.first` finder when the
  // match set is still empty.
  await tester.scrollUntilVisible(
    finder,
    150,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 80,
  );
  await tester.pumpAndSettle();
}

/// Lets any open snackbar expire so it cannot block taps near the bottom.
Future<void> flushSnackbars(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void registerAllFlowTests({bool simulatePhoneSurface = false}) {
  _simulatePhoneSurface = simulatePhoneSurface;
  testWidgets('Auth: onboarding carousel, role selection, signup + onboarding',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Book instantly or get quotes'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('AI that does the matchmaking'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('How do you want to use ExpertPro?'), findsOneWidget);

    await tester.tap(find.text('I provide services'));
    await tester.pumpAndSettle();
    expect(find.text('Sign up as a service provider'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Test Provider');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'testpro@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'supersecret1');
    await tester.tap(
        find.text('I agree to the Terms of Service and Privacy Policy'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Build your professional profile'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'Test plumber pro');
    await tester.enterText(find.byType(TextField).at(2),
        'Experienced test plumber with quality service.');
    await tester.enterText(find.byType(TextField).at(3), '80');
    await tester.enterText(find.byType(TextField).at(4), '6');
    await scrollTo(tester, find.widgetWithText(FilterChip, 'Plumbing'));
    await tester.tap(find.widgetWithText(FilterChip, 'Plumbing'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Finish setup'));
    await tester.tap(find.text('Finish setup'));
    await tester.pumpAndSettle();
    expect(find.text('Provider dashboard'), findsOneWidget);
  });

  testWidgets('Auth: wrong password error and forgot-password flow',
      (tester) async {
    await pumpApp(tester);
    await goToLogin(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'maria@demo.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect password.'), findsOneWidget);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'maria@demo.com');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text('Check your inbox'), findsOneWidget);
    await tester.tap(find.text('Back to log in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Customer: home, category browse, provider detail, favorite',
      (tester) async {
    await loginWithChip(tester, 'Customer');
    expect(find.textContaining('Hi, Maria'), findsOneWidget);

    await scrollTo(tester, find.text('Plumbing'));
    await tester.tap(find.text('Plumbing').first);
    await tester.pumpAndSettle();
    expect(find.text('Leaks, installs, drains and water heaters'),
        findsOneWidget);
    expect(find.text('Carlos Rivera'), findsWidgets);

    // Subcategory filter keeps Carlos (he offers Leak Repair).
    await tester.tap(find.widgetWithText(FilterChip, 'Leak Repair'));
    await tester.pumpAndSettle();
    expect(find.text('Carlos Rivera'), findsWidgets);

    await tester.tap(find.text('Carlos Rivera').first);
    await tester.pumpAndSettle();
    expect(find.text('Master Plumber · Same-day service'), findsWidgets);
    await scrollTo(tester, find.text('Services & pricing'));
    expect(find.text('Services & pricing'), findsOneWidget);

    // Toggle favorite off and back on (Maria has Carlos favorited in seed).
    expect(db.favorites.any((f) =>
        f.customerUserId == 'cust-1' && f.providerUserId == 'prov-1'), isTrue);
    await tester.tap(find.byIcon(Icons.favorite).first);
    await tester.pumpAndSettle();
    expect(db.favorites.any((f) =>
        f.customerUserId == 'cust-1' && f.providerUserId == 'prov-1'), isFalse);
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pumpAndSettle();
    expect(db.favorites.any((f) =>
        f.customerUserId == 'cust-1' && f.providerUserId == 'prov-1'), isTrue);

    await scrollTo(tester, find.text('Similar pros'));
    expect(find.text('Suggested by AI'), findsOneWidget);
  });

  testWidgets('Customer: semantic search, filters and sorting',
      (tester) async {
    await loginWithChip(tester, 'Customer');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextField).first, 'my AC blows warm air');
    await tester.pumpAndSettle();
    expect(find.text('Semantic search active'), findsOneWidget);
    expect(find.text('Omar Haddad'), findsWidgets);

    await tester.enterText(
        find.byType(TextField).first, 'wifi keeps dropping upstairs');
    await tester.pumpAndSettle();
    expect(find.text('Ken Nakamura'), findsWidgets);

    // Filters bottom sheet.
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verified pros only'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('Lena Petrova'), findsNothing); // unverified filtered out

    // Sort bottom sheet.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Best match'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Highest rating'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Top rated'), findsOneWidget);
  });

  testWidgets('Customer: instant booking with promo, payment, then cancel',
      (tester) async {
    await loginWithChip(tester, 'Customer');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'leak');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carlos Rivera').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book now'));
    await tester.pumpAndSettle();

    // Step 1: choose service.
    await tester.tap(find.text('Leak Detection & Repair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 2: schedule (keep defaults).
    expect(find.text('Pick date & time'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 3: details.
    await tester.enterText(find.byType(TextField).at(1),
        'Kitchen sink leaking under the cabinet, water pooling.');
    await tester.pumpAndSettle();
    expect(find.text('AI summary (sent to the pro)'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 4: pay with promo code.
    expect(find.text('Review & pay'), findsOneWidget);
    await scrollTo(tester, find.text('Apply'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Promo code (try WELCOME10)'),
        'WELCOME10');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Promo WELCOME10'), findsOneWidget);
    await tester.tap(find.textContaining('Pay \$'));
    await tester.pumpAndSettle();

    // Booking detail with payment held in escrow.
    expect(find.text('In escrow'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    final booking = db.bookings.last;
    expect(booking.customerUserId, 'cust-1');
    expect(booking.status, BookingStatus.confirmed);
    final payment = db.payments.last;
    expect(payment.bookingId, booking.id);
    expect(payment.discount, closeTo(9.5, 0.01));

    await flushSnackbars(tester);

    // Cancel the booking; payment must be refunded.
    await scrollTo(tester, find.text('Cancel booking'));
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel booking').last);
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
    expect(payment.status, PaymentStatus.refunded);
    expect(booking.status, BookingStatus.cancelled);
  });

  testWidgets('Customer: quote request flow (non-instant provider)',
      (tester) async {
    await loginWithChip(tester, 'Customer');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'heat pump');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Omar Haddad').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request quote'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Heat Pump Installation Consult'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1),
        'Replace old furnace with an efficient heat pump system.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Review your request'), findsOneWidget);
    await tester.tap(find.text('Send quote request'));
    await tester.pumpAndSettle();
    expect(find.text('Quote Requested'), findsOneWidget);
    expect(find.text('Awaiting quote from the pro'), findsOneWidget);
    final booking = db.bookings.last;
    expect(booking.type, BookingType.quote);
    expect(db.quotes.last.bookingId, booking.id);
  });

  testWidgets('Customer: accept a received quote (Priya)', (tester) async {
    await loginManual(tester, 'priya@demo.com', 'demo1234');
    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EV Charger Installation (Level 2)').first);
    await tester.pumpAndSettle();
    expect(find.text('\$690.00'), findsWidgets);
    await scrollTo(tester, find.text('Accept quote'));
    await tester.tap(find.text('Accept quote'));
    await tester.pumpAndSettle();
    expect(find.text('Pending Confirmation'), findsOneWidget);
    expect(db.quotes.firstWhere((q) => q.id == 'qt-1').status,
        QuoteStatus.accepted);
  });

  testWidgets('Chat: send message, AI moderation, unread cleared',
      (tester) async {
    await loginManual(tester, 'priya@demo.com', 'demo1234');
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.text('Dana Whitfield'), findsOneWidget);
    await tester.tap(find.text('Dana Whitfield'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextField), 'Thanks! The quote looks good.');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text('Thanks! The quote looks good.'), findsOneWidget);

    // Off-platform payment attempt should be flagged by AI moderation.
    await tester.enterText(
        find.byType(TextField), 'Can I just venmo me directly to avoid the fee?');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.textContaining('off-platform'), findsOneWidget);
    expect(db.chatMessages.last.flaggedByAi, isTrue);

    // Opening the thread must mark Dana's message as read.
    expect(
        db.chatMessages.firstWhere((m) => m.id == 'cm-4').read, isTrue);
    await flushSnackbars(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Messages'), findsWidgets);
  });

  testWidgets('AI assistant: customer problem → category + provider matches',
      (tester) async {
    await loginWithChip(tester, 'Customer');
    await tester.tap(find.text('Not sure what you need?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),
        'There is a water stain growing on my ceiling');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.textContaining('Plumbing'), findsWidgets);
    expect(find.text('Browse Plumbing'), findsOneWidget);
    await tester.tap(find.text('Browse Plumbing'));
    await tester.pumpAndSettle();
    expect(find.text('Leaks, installs, drains and water heaters'),
        findsOneWidget);
  });

  testWidgets('Notifications: digest, mark all read, deep link',
      (tester) async {
    await loginWithChip(tester, 'Customer');
    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.pumpAndSettle();
    expect(find.text('AI digest'), findsOneWidget);
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(
        db.notifications
            .where((n) => n.userId == 'cust-1')
            .every((n) => n.read),
        isTrue);
    await tester.tap(find.text('Upcoming booking'));
    await tester.pumpAndSettle();
    expect(find.text('Deep Cleaning (3bd/2ba)'), findsOneWidget);
  });

  testWidgets('Customer: profile edit, favorites, payments receipt, support',
      (tester) async {
    await loginWithChip(tester, 'Customer');
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('My profile'), findsOneWidget);

    // Edit profile dialog.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Maria González'), 'Maria G. López');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Maria G. López'), findsWidgets);

    // Favorites + saved searches.
    await scrollTo(tester, find.text('Saved pros & searches'));
    await tester.tap(find.text('Saved pros & searches'));
    await tester.pumpAndSettle();
    expect(find.text('water heater replacement'), findsOneWidget);
    expect(find.text('Carlos Rivera'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Payments + receipt dialog.
    await scrollTo(tester, find.text('All payments & receipts'));
    await tester.tap(find.text('All payments & receipts'));
    await tester.pumpAndSettle();
    expect(find.text('Total spent'), findsOneWidget);
    await tester.tap(find.text('Receipt').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Receipt pay-'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Support: AI answer + new ticket.
    await scrollTo(tester, find.text('Support & disputes'));
    await tester.tap(find.text('Support & disputes'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField).first, 'When do I get my refund?');
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Refunds are issued'), findsOneWidget);
    await tester.tap(find.text('New ticket'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Subject'), 'Question about invoices');
    await tester.enterText(find.widgetWithText(TextField, 'Describe the issue'),
        'Can I get a monthly invoice summary?');
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Question about invoices'), findsOneWidget);
  });

  testWidgets('Review: full lifecycle — book, provider completes, customer reviews',
      (tester) async {
    // The seed has no unreviewed completed customer booking, so drive the whole
    // path: Maria books Carlos, Carlos completes it, then Maria reviews him.
    final carlos = db.providerProfiles.firstWhere((p) => p.userId == 'prov-1');
    final ratingBefore = carlos.rating;
    final countBefore = carlos.reviewCount;

    // 1. Maria books Carlos (instant).
    await loginWithChip(tester, 'Customer');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'drain cleaning');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carlos Rivera').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drain Cleaning'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1),
        'Main line draining slowly, needs a hydro-jet.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Pay \$'));
    await tester.pumpAndSettle();
    final bookingId = db.bookings.last.id;
    await flushSnackbars(tester);

    // 2. Carlos completes the job. The mock DB is a singleton, so re-pumping a
    // fresh app keeps the data and just resets the session for a new login.
    await loginManual(tester, 'carlos@demo.com', 'demo1234');
    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drain Cleaning').first);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Start job'));
    await tester.tap(find.text('Start job'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Mark completed'));
    await tester.tap(find.text('Mark completed'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);

    // 3. Maria reviews Carlos.
    await loginManual(tester, 'maria@demo.com', 'demo1234');
    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drain Cleaning').first);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Leave a review'));
    await tester.tap(find.text('Leave a review'));
    await tester.pumpAndSettle();
    expect(find.text('How was your experience?'), findsOneWidget);
    await tester.enterText(find.byType(TextField),
        'Fast, tidy and explained everything. Highly recommend Carlos!');
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();

    final review = db.reviews.last;
    expect(review.bookingId, bookingId);
    expect(review.authorUserId, 'cust-1');
    expect(review.targetUserId, 'prov-1');
    expect(review.flagged, isFalse);
    // Aggregate updates as a running average (regression guard).
    expect(carlos.reviewCount, countBefore + 1);
    expect((carlos.rating - ratingBefore).abs(), lessThan(0.05));
  });

  testWidgets('Provider: dashboard, services CRUD, availability, portfolio',
      (tester) async {
    await loginWithChip(tester, 'Provider');
    expect(find.text('Provider dashboard'), findsOneWidget);
    expect(find.textContaining('AI profile coach'), findsOneWidget);

    // Services: add a new one.
    await scrollTo(tester, find.text('Services'));
    await tester.tap(find.text('Services'));
    await tester.pumpAndSettle();
    expect(find.text('My services'), findsOneWidget);
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Title'), 'Gas Line Inspection');
    await tester.enterText(find.widgetWithText(TextField, 'Description'),
        'Full gas line leak inspection with pressure test.');
    await tester.enterText(find.widgetWithText(TextField, 'Price (\$)'), '120');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Gas Line Inspection'), findsOneWidget);
    expect(db.services.last.title, 'Gas Line Inspection');
    await flushSnackbars(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Availability: edit hours + add nothing destructive.
    await scrollTo(tester, find.text('Availability'));
    await tester.tap(find.text('Availability'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly schedule'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Hours — Monday'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Portfolio: new gallery + media.
    await scrollTo(tester, find.text('Portfolio'));
    await tester.tap(find.text('Portfolio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New gallery'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Title'), 'Drain jobs');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Drain jobs'), findsOneWidget);
    await scrollTo(tester, find.text('Drain jobs'));
    await tester.tap(find.text('Add media').last);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Caption'), 'Cleared main line clog');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(db.portfolioMedia.last.caption, 'Cleared main line clog');
    await flushSnackbars(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Earnings dashboard.
    await tester.tap(find.text('Earnings').last);
    await tester.pumpAndSettle();
    expect(find.text('Available for payout'), findsOneWidget);
    expect(find.text('AI pricing insight'), findsOneWidget);

    // Provider AI assistant.
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('AI profile coach'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'review my profile');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.textContaining('profile quality score'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Settings: toggles + log out.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Verified — badge active'), findsOneWidget);
    await scrollTo(tester, find.text('Instant booking'));
    await tester.tap(find.text('Instant booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Instant booking'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Log out'));
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Provider: respond to a quote request with AI draft (Mike)',
      (tester) async {
    await loginManual(tester, 'mike@demo.com', 'demo1234');
    expect(find.textContaining('New leads'), findsOneWidget);
    await tester.tap(find.text('Custom Built-in Shelving').first);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Send quote (AI-assisted)'));
    await tester.tap(find.text('Send quote (AI-assisted)'));
    await tester.pumpAndSettle();
    expect(find.text('AI draft'), findsOneWidget);
    await tester.tap(find.text('Send quote').last);
    await tester.pumpAndSettle();
    expect(find.text('Quote Received'), findsOneWidget);
    final quote = db.quotes.firstWhere((q) => q.bookingId == 'bk-6');
    expect(quote.status, QuoteStatus.sent);
    expect(quote.amount, greaterThan(0));
  });

  testWidgets('Provider: job lifecycle start → complete releases escrow',
      (tester) async {
    await loginManual(tester, 'sofia@demo.com', 'demo1234');
    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deep Cleaning (3bd/2ba)').first);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Start job'));
    await tester.tap(find.text('Start job'));
    await tester.pumpAndSettle();
    expect(find.text('In Progress'), findsOneWidget);
    await scrollTo(tester, find.text('Mark completed'));
    await tester.tap(find.text('Mark completed'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(db.payments.firstWhere((p) => p.bookingId == 'bk-2').status,
        PaymentStatus.released);
  });

  testWidgets('Provider: confirm booking after accepted quote (Lena)',
      (tester) async {
    await loginManual(tester, 'lena@demo.com', 'demo1234');
    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interior Room Painting').first);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Confirm booking'));
    await tester.tap(find.text('Confirm booking'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets('Company: dashboard with team card', (tester) async {
    await loginWithChip(tester, 'Company');
    expect(find.text('Company dashboard'), findsOneWidget);
    await scrollTo(tester, find.text('VoltEdge Electrical LLC'));
    expect(find.text('Dana Whitfield'), findsOneWidget);
    await tester.tap(find.text('Invite member'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invite link copied'), findsOneWidget);
  });

  testWidgets('Admin: overview, users, verification, disputes, reviews, catalog',
      (tester) async {
    await loginWithChip(tester, 'Admin');
    expect(find.text('GMV'), findsOneWidget);
    expect(find.text('AI risk radar'), findsOneWidget);

    // Users: suspend + reinstate Lucas.
    await tester.tap(find.widgetWithText(Tab, 'Users'));
    await tester.pumpAndSettle();
    final lucasCard = find.widgetWithText(Card, 'Lucas Mendoza');
    final listScrollable = find
        .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(lucasCard, 120,
        scrollable: listScrollable);
    await tester.pumpAndSettle();
    await tester.tap(
        find.descendant(of: lucasCard, matching: find.byType(Switch)));
    await tester.pumpAndSettle();
    expect(db.users.firstWhere((u) => u.id == 'cust-4').suspended, isTrue);
    await tester.tap(
        find.descendant(of: lucasCard, matching: find.byType(Switch)));
    await tester.pumpAndSettle();
    expect(db.users.firstWhere((u) => u.id == 'cust-4').suspended, isFalse);

    // Verification: approve the first pending request.
    await tester.tap(find.widgetWithText(Tab, 'Verification'));
    await tester.pumpAndSettle();
    final pendingBefore = db.verificationRequests
        .where((v) => v.status == VerificationStatus.pending)
        .length;
    expect(pendingBefore, greaterThan(0));
    await tester.tap(find.text('Approve').first);
    await tester.pumpAndSettle();
    expect(
        db.verificationRequests
            .where((v) => v.status == VerificationStatus.pending)
            .length,
        pendingBefore - 1);

    // Disputes: refund the customer.
    await tester.tap(find.widgetWithText(Tab, 'Disputes'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Refund customer'));
    await tester.tap(find.text('Refund customer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Resolved in favor of customer'),
        findsOneWidget);
    expect(db.payments.firstWhere((p) => p.bookingId == 'bk-9').status,
        PaymentStatus.refunded);

    // Reviews: publish the flagged one.
    await tester.tap(find.widgetWithText(Tab, 'Reviews'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();
    expect(find.text('No reviews awaiting moderation'), findsOneWidget);

    // Catalog renders categories, featured listings and promo codes.
    await tester.tap(find.widgetWithText(Tab, 'Catalog'));
    await tester.pumpAndSettle();
    expect(find.text('Categories'), findsOneWidget);

    // AI logs.
    await tester.tap(find.widgetWithText(Tab, 'AI logs'));
    await tester.pumpAndSettle();
    expect(find.text('AI transparency log'), findsOneWidget);
    // The log list renders newest-first from the activity log; semantic_search
    // entries are recorded by the search flows. Assert at least one log card is
    // visible and the underlying data is present (the entry itself may be below
    // the fold in this lazily-built, tab-nested list).
    expect(find.byType(Card), findsWidgets);
    expect(db.aiActivityLogs.any((l) => l.feature == 'semantic_search'), isTrue);

    // Admin alerts + log out.
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsWidgets);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Log out'));
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
