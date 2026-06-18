import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final items = app.repo.notificationsFor(me.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: app.markAllNotificationsRead,
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: CenteredContent(
        child: items.isEmpty
            ? const EmptyState(
                icon: Icons.notifications_none, title: 'No notifications')
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AiCard(
                    title: 'AI digest',
                    child: Text(app.ai.notificationDigest(items),
                        style: const TextStyle(fontSize: 13)),
                  ),
                  const SizedBox(height: 12),
                  for (final n in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          onTap: () {
                            n.read = true;
                            app.touch();
                            if (n.routeTarget != null) {
                              context.push(n.routeTarget!);
                            }
                          },
                          leading: CircleAvatar(
                            backgroundColor: _color(n.kind).withValues(alpha: 0.12),
                            child: Icon(_icon(n.kind),
                                color: _color(n.kind), size: 20),
                          ),
                          title: Text(n.title,
                              style: TextStyle(
                                  fontWeight: n.read
                                      ? FontWeight.w500
                                      : FontWeight.w800)),
                          subtitle: Text(n.body,
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: Text(relativeTime(n.at),
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary)),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  IconData _icon(NotificationKind kind) => switch (kind) {
        NotificationKind.booking => Icons.event_available,
        NotificationKind.message => Icons.chat_bubble_outline,
        NotificationKind.payment => Icons.payments_outlined,
        NotificationKind.review => Icons.star_outline,
        NotificationKind.promo => Icons.local_offer_outlined,
        NotificationKind.system => Icons.info_outline,
        NotificationKind.reminder => Icons.alarm,
        NotificationKind.ai => Icons.auto_awesome,
      };

  Color _color(NotificationKind kind) => switch (kind) {
        NotificationKind.booking => AppTheme.info,
        NotificationKind.message => AppTheme.navy,
        NotificationKind.payment => AppTheme.success,
        NotificationKind.review => AppTheme.amber,
        NotificationKind.promo => AppTheme.danger,
        NotificationKind.system => AppTheme.textSecondary,
        NotificationKind.reminder => AppTheme.amber,
        NotificationKind.ai => AppTheme.aiPurple,
      };
}
