import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Admin control center: KPIs, users, verifications, disputes, reviews
/// moderation, bookings/payments overview, categories and AI oversight.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Users'),
              Tab(text: 'Verification'),
              Tab(text: 'Disputes'),
              Tab(text: 'Reviews'),
              Tab(text: 'Catalog'),
              Tab(text: 'AI logs'),
            ],
          ),
        ),
        body: const CenteredContent(
          child: TabBarView(
            children: [
              _OverviewTab(),
              _UsersTab(),
              _VerificationTab(),
              _DisputesTab(),
              _ReviewsTab(),
              _CatalogTab(),
              _AiLogsTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final db = app.repo.db;
    final gmv = db.payments
        .where((p) =>
            p.status == PaymentStatus.released ||
            p.status == PaymentStatus.held)
        .fold<double>(0, (s, p) => s + p.amount);
    final fees = db.payments
        .where((p) => p.status != PaymentStatus.refunded)
        .fold<double>(0, (s, p) => s + p.fee);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: Responsive.isMobile(context) ? 2 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: [
            StatTile(
                label: 'Users', value: '${db.users.length}',
                icon: Icons.people_outline),
            StatTile(
                label: 'Providers',
                value: '${db.providerProfiles.length}',
                icon: Icons.engineering_outlined),
            StatTile(
                label: 'Bookings', value: '${db.bookings.length}',
                icon: Icons.event_note_outlined),
            StatTile(
                label: 'GMV', value: money.format(gmv),
                icon: Icons.trending_up, color: AppTheme.success),
            StatTile(
                label: 'Platform fees', value: money.format(fees),
                icon: Icons.account_balance_outlined,
                color: AppTheme.success),
            StatTile(
                label: 'Open disputes',
                value:
                    '${db.disputes.where((d) => d.status != DisputeStatus.resolved).length}',
                icon: Icons.gavel_outlined, color: AppTheme.danger),
            StatTile(
                label: 'Pending verifications',
                value:
                    '${db.verificationRequests.where((v) => v.status == VerificationStatus.pending).length}',
                icon: Icons.verified_outlined, color: AppTheme.amber),
            StatTile(
                label: 'Flagged reviews',
                value: '${db.reviews.where((r) => r.flagged).length}',
                icon: Icons.flag_outlined, color: AppTheme.danger),
          ],
        ),
        const SectionHeader(title: 'AI risk radar'),
        AiCard(
          title: 'Accounts with elevated risk signals',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final u in db.users.where((u) =>
                  u.role != UserRole.admin &&
                  app.ai.riskFor(u.id).score >= 0.3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Builder(builder: (context) {
                    final risk = app.ai.riskFor(u.id);
                    return Text(
                      '• ${u.name} — ${risk.level} (${risk.reasons.first})',
                      style: const TextStyle(fontSize: 13),
                    );
                  }),
                ),
              if (!db.users.any((u) =>
                  u.role != UserRole.admin &&
                  app.ai.riskFor(u.id).score >= 0.3))
                const Text('No elevated-risk accounts detected.',
                    style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        const SectionHeader(title: 'Recent admin actions'),
        for (final a in db.adminActions.reversed.take(6))
          Card(
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.admin_panel_settings_outlined,
                  size: 20),
              title: Text(
                  '${a.action.replaceAll('_', ' ')} → ${a.targetType} ${a.targetId}',
                  style: const TextStyle(fontSize: 13.5)),
              trailing: Text(relativeTime(a.at),
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary)),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _UsersTab extends StatelessWidget {
  const _UsersTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final users =
        app.repo.db.users.where((u) => u.role != UserRole.admin).toList();
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: users.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, i) {
        final u = users[i];
        final risk = app.ai.riskFor(u.id);
        return Card(
          child: ListTile(
            leading: UserAvatar(name: u.name, radius: 20),
            title: Row(
              children: [
                Flexible(
                  child: Text(u.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                StatusChip(label: u.role.label, color: AppTheme.info),
              ],
            ),
            subtitle: Text('${u.email} · risk: ${risk.level}'),
            trailing: Switch(
              value: !u.suspended,
              activeThumbColor: AppTheme.success,
              onChanged: (active) {
                app.setSuspended(u, !active);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(active
                        ? '${u.name} reinstated'
                        : '${u.name} suspended')));
              },
            ),
          ),
        );
      },
    );
  }
}

class _VerificationTab extends StatelessWidget {
  const _VerificationTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final requests = app.repo.db.verificationRequests
        .where((v) => v.status == VerificationStatus.pending)
        .toList();
    if (requests.isEmpty) {
      return const EmptyState(
          icon: Icons.verified_outlined,
          title: 'No pending verification requests');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final v = requests[i];
        final user = app.repo.userById(v.providerUserId);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UserAvatar(name: user?.name ?? '?', radius: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(user?.name ?? 'Provider',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800)),
                    ),
                    Text(relativeTime(v.submittedAt),
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(v.documentsNote, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.danger,
                            side: const BorderSide(color: AppTheme.danger)),
                        onPressed: () => app.resolveVerification(v, false),
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.success),
                        onPressed: () => app.resolveVerification(v, true),
                        child: const Text('Approve'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DisputesTab extends StatelessWidget {
  const _DisputesTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final disputes = app.repo.db.disputes;
    if (disputes.isEmpty) {
      return const EmptyState(
          icon: Icons.gavel_outlined, title: 'No disputes');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: disputes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final d = disputes[i];
        final opener = app.repo.userById(d.openedByUserId);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                          'Booking ${d.bookingId} · by ${opener?.name ?? '?'}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800)),
                    ),
                    StatusChip(
                      label: d.status.name,
                      color: d.status == DisputeStatus.resolved
                          ? AppTheme.success
                          : AppTheme.amber,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(d.reason, style: const TextStyle(fontSize: 13.5)),
                if (d.resolution != null) ...[
                  const SizedBox(height: 8),
                  Text('Resolution: ${d.resolution}',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.success)),
                ],
                if (d.status != DisputeStatus.resolved) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              _resolve(context, app, d, refund: true),
                          child: const Text('Refund customer'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () =>
                              _resolve(context, app, d, refund: false),
                          child: const Text('Side with provider'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _resolve(BuildContext context, AppState app, Dispute d,
      {required bool refund}) {
    d.status = DisputeStatus.resolved;
    d.resolution = refund
        ? 'Resolved in favor of customer — payment refunded.'
        : 'Resolved in favor of provider — payment released.';
    final payment =
        app.repo.db.payments.where((p) => p.bookingId == d.bookingId).lastOrNull;
    if (payment != null) {
      payment.status =
          refund ? PaymentStatus.refunded : PaymentStatus.released;
    }
    final booking = app.repo.bookingById(d.bookingId);
    if (booking != null) {
      booking.status =
          refund ? BookingStatus.cancelled : BookingStatus.completed;
    }
    app.adminAct('resolved_dispute', 'dispute', d.id);
  }
}

class _ReviewsTab extends StatelessWidget {
  const _ReviewsTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final flagged = app.repo.db.reviews.where((r) => r.flagged).toList();
    if (flagged.isEmpty) {
      return const EmptyState(
          icon: Icons.rate_review_outlined,
          title: 'No reviews awaiting moderation',
          subtitle: 'AI-flagged reviews appear here for human decision.');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: flagged.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final r = flagged[i];
        final author = app.repo.userById(r.authorUserId);
        final target = app.repo.userById(r.targetUserId);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${author?.name ?? '?'} → ${target?.name ?? '?'}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('"${r.comment}"',
                    style: const TextStyle(
                        fontSize: 13.5, fontStyle: FontStyle.italic)),
                if (r.aiModerationNote != null) ...[
                  const SizedBox(height: 8),
                  AiCard(
                    title: 'AI moderation',
                    child: Text(r.aiModerationNote!,
                        style: const TextStyle(fontSize: 12.5)),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.danger,
                            side: const BorderSide(color: AppTheme.danger)),
                        onPressed: () {
                          app.repo.db.reviews.remove(r);
                          app.adminAct('removed_review', 'review', r.id);
                        },
                        child: const Text('Remove'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          r.flagged = false;
                          app.adminAct('approved_review', 'review', r.id);
                        },
                        child: const Text('Publish'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CatalogTab extends StatelessWidget {
  const _CatalogTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionHeader(title: 'Categories'),
        for (final c in app.repo.categories())
          Card(
            child: ListTile(
              leading: Icon(categoryIcon(c.iconName), color: AppTheme.navy),
              title: Text(c.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '${app.repo.subcategoriesOf(c.id).length} subcategories · '
                  '${app.repo.providersInCategory(c.id).length} providers'),
              trailing: c.trending
                  ? const StatusChip(
                      label: '🔥 Trending', color: AppTheme.amber)
                  : null,
            ),
          ),
        const SectionHeader(title: 'Featured listings'),
        for (final f in app.repo.db.featuredListings)
          Card(
            child: ListTile(
              leading: const Icon(Icons.workspace_premium,
                  color: AppTheme.amber),
              title: Text(
                  app.repo.userById(f.providerUserId)?.name ?? 'Provider',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '${f.placement} · until ${shortDate.format(f.endsAt)}'),
              trailing: StatusChip(
                label: f.isActive ? 'Active' : 'Expired',
                color: f.isActive ? AppTheme.success : AppTheme.danger,
              ),
            ),
          ),
        const SectionHeader(title: 'Promo codes'),
        for (final p in app.repo.db.promoCodes)
          Card(
            child: ListTile(
              leading: const Icon(Icons.local_offer_outlined),
              title: Text('${p.code} — ${p.percentOff.round()}% off',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Expires ${shortDate.format(p.expiresAt)}'),
              trailing: Switch(
                value: p.active,
                onChanged: (v) {
                  p.active = v;
                  app.touch();
                },
              ),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _AiLogsTab extends StatelessWidget {
  const _AiLogsTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final logs = app.repo.db.aiActivityLogs.reversed.toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const AiCard(
          title: 'AI transparency log',
          child: Text(
              'Every AI feature call is recorded here for auditability: matching, search, moderation, drafting and assistants.',
              style: TextStyle(fontSize: 12.5)),
        ),
        const SizedBox(height: 10),
        for (final l in logs)
          Card(
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.auto_awesome,
                  size: 18, color: AppTheme.aiPurple),
              title: Text(l.feature,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5)),
              subtitle: Text('in: ${l.input}\nout: ${l.output}',
                  style: const TextStyle(fontSize: 12)),
              trailing: Text(relativeTime(l.at),
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textSecondary)),
            ),
          ),
      ],
    );
  }
}
