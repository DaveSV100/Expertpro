import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';

class _NavItem {
  const _NavItem(this.route, this.icon, this.selectedIcon, this.label);
  final String route;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Role-aware navigation shell: bottom bar on mobile, rail on desktop/web.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _customerItems = [
    _NavItem('/home', Icons.home_outlined, Icons.home, 'Home'),
    _NavItem('/search', Icons.search_outlined, Icons.search, 'Search'),
    _NavItem('/bookings', Icons.event_note_outlined, Icons.event_note, 'Bookings'),
    _NavItem('/chats', Icons.chat_bubble_outline, Icons.chat_bubble, 'Messages'),
    _NavItem('/profile', Icons.person_outline, Icons.person, 'Profile'),
  ];

  static const _providerItems = [
    _NavItem('/home', Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
    _NavItem('/bookings', Icons.work_outline, Icons.work, 'Jobs'),
    _NavItem('/chats', Icons.chat_bubble_outline, Icons.chat_bubble, 'Messages'),
    _NavItem('/earnings', Icons.bar_chart_outlined, Icons.bar_chart, 'Earnings'),
    _NavItem('/settings', Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  static const _adminItems = [
    _NavItem('/admin', Icons.admin_panel_settings_outlined,
        Icons.admin_panel_settings, 'Admin'),
    _NavItem('/notifications', Icons.notifications_outlined,
        Icons.notifications, 'Alerts'),
    _NavItem('/settings', Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  List<_NavItem> _items(UserRole? role) => switch (role) {
        UserRole.admin => _adminItems,
        UserRole.provider || UserRole.company => _providerItems,
        _ => _customerItems,
      };

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = _items(app.me?.role);
    final location = GoRouterState.of(context).uri.path;
    var index = items.indexWhere((i) => location.startsWith(i.route));
    if (index < 0) index = 0;
    final unread = app.me == null ? 0 : app.repo.unreadCount(app.me!.id);

    Widget iconFor(_NavItem item, bool selected) {
      final icon = Icon(selected ? item.selectedIcon : item.icon);
      if (item.route == '/chats' && unread > 0) {
        return Badge(
          label: Text('$unread'),
          backgroundColor: AppTheme.amber,
          child: icon,
        );
      }
      return icon;
    }

    if (!Responsive.isMobile(context)) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: (i) => context.go(items[i].route),
              labelType: NavigationRailLabelType.all,
              backgroundColor: Colors.white,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    const Icon(Icons.handyman_rounded,
                        color: AppTheme.navy, size: 30),
                    const SizedBox(height: 4),
                    Text('ExpertPro',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy.withValues(alpha: 0.8))),
                  ],
                ),
              ),
              destinations: [
                for (final item in items)
                  NavigationRailDestination(
                    icon: iconFor(item, false),
                    selectedIcon: iconFor(item, true),
                    label: Text(item.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1, color: AppTheme.cardBorder),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(items[i].route),
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: iconFor(item, false),
              selectedIcon: iconFor(item, true),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
