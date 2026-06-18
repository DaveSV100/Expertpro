import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/onboarding_screen.dart';
import '../screens/auth/role_selection_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/customer/booking_flow_screen.dart';
import '../screens/customer/category_screen.dart';
import '../screens/customer/customer_home_screen.dart';
import '../screens/customer/customer_profile_screen.dart';
import '../screens/customer/favorites_screen.dart';
import '../screens/customer/provider_detail_screen.dart';
import '../screens/customer/search_screen.dart';
import '../screens/provider/availability_screen.dart';
import '../screens/provider/earnings_screen.dart';
import '../screens/provider/my_services_screen.dart';
import '../screens/provider/portfolio_screen.dart';
import '../screens/provider/provider_home_screen.dart';
import '../screens/shared/ai_assistant_screen.dart';
import '../screens/shared/booking_detail_screen.dart';
import '../screens/shared/bookings_screen.dart';
import '../screens/shared/chat_screens.dart';
import '../screens/shared/notifications_screen.dart';
import '../screens/shared/payments_screen.dart';
import '../screens/shared/review_screen.dart';
import '../screens/shared/settings_screen.dart';
import '../screens/shared/support_screen.dart';
import '../state/app_state.dart';
import 'app_shell.dart';

GoRouter buildRouter(AppState app) {
  const authRoutes = {
    '/splash', '/welcome', '/login', '/signup', '/forgot-password',
    '/role-selection',
  };

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: app,
    redirect: (context, state) {
      final path = state.uri.path;
      final signedIn = app.auth.isSignedIn;
      final inAuthFlow = authRoutes.contains(path);

      if (!signedIn) {
        return inAuthFlow ? null : '/welcome';
      }
      final user = app.me!;
      if (!user.onboardingComplete && user.role != UserRole.admin) {
        return path == '/onboarding' ? null : '/onboarding';
      }
      if (inAuthFlow || path == '/onboarding' || path == '/') {
        return user.role == UserRole.admin ? '/admin' : '/home';
      }
      if (path.startsWith('/admin') && user.role != UserRole.admin) {
        return '/home';
      }
      return null;
    },
    routes: [
      // ---------------- Auth & onboarding ----------------
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(
          path: '/role-selection',
          builder: (_, __) => const RoleSelectionScreen()),
      GoRoute(
        path: '/signup',
        builder: (_, state) {
          final roleName = state.uri.queryParameters['role'];
          final role = UserRole.values
              .where((r) => r.name == roleName)
              .firstOrNull ??
              UserRole.customer;
          return SignupScreen(role: role);
        },
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
          path: '/forgot-password',
          builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(
          path: '/onboarding', builder: (_, __) => const OnboardingScreen()),

      // ---------------- Main shell (role-aware tabs) ----------------
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, _) {
              final role = app.me?.role;
              return role == UserRole.provider || role == UserRole.company
                  ? const ProviderHomeScreen()
                  : const CustomerHomeScreen();
            },
          ),
          GoRoute(
            path: '/search',
            builder: (_, state) => SearchScreen(
              initialQuery: state.uri.queryParameters['q'],
              initialCategoryId: state.uri.queryParameters['category'],
            ),
          ),
          GoRoute(path: '/bookings', builder: (_, __) => const BookingsScreen()),
          GoRoute(path: '/chats', builder: (_, __) => const ChatListScreen()),
          GoRoute(
              path: '/profile',
              builder: (_, __) => const CustomerProfileScreen()),
          GoRoute(
              path: '/earnings', builder: (_, __) => const EarningsScreen()),
          GoRoute(
              path: '/settings', builder: (_, __) => const SettingsScreen()),
          GoRoute(
              path: '/admin',
              builder: (_, __) => const AdminDashboardScreen()),
          GoRoute(
              path: '/notifications',
              builder: (_, __) => const NotificationsScreen()),
        ],
      ),

      // ---------------- Pushed full-screen routes ----------------
      GoRoute(
        path: '/categories/:id',
        builder: (_, state) =>
            CategoryScreen(categoryId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/providers/:id',
        builder: (_, state) =>
            ProviderDetailScreen(providerUserId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/book/:providerId',
        builder: (_, state) => BookingFlowScreen(
          providerUserId: state.pathParameters['providerId']!,
          initialServiceId: state.uri.queryParameters['service'],
        ),
      ),
      GoRoute(
        path: '/bookings/:id',
        builder: (_, state) =>
            BookingDetailScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chat/:threadId',
        builder: (_, state) =>
            ChatScreen(threadId: state.pathParameters['threadId']!),
      ),
      GoRoute(
        path: '/review/:bookingId',
        builder: (_, state) =>
            ReviewScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(path: '/favorites', builder: (_, __) => const FavoritesScreen()),
      GoRoute(path: '/payments', builder: (_, __) => const PaymentsScreen()),
      GoRoute(path: '/support', builder: (_, __) => const SupportScreen()),
      GoRoute(
          path: '/assistant', builder: (_, __) => const AiAssistantScreen()),
      GoRoute(
          path: '/availability',
          builder: (_, __) => const AvailabilityScreen()),
      GoRoute(path: '/portfolio', builder: (_, __) => const PortfolioScreen()),
      GoRoute(
          path: '/my-services', builder: (_, __) => const MyServicesScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri.path}')),
    ),
  );
}
