import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/provider_card.dart';

/// Full provider/company profile: trust signals, services, portfolio,
/// reviews, availability and contact/booking actions.
class ProviderDetailScreen extends StatelessWidget {
  const ProviderDetailScreen({super.key, required this.providerUserId});

  final String providerUserId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profile = app.repo.providerProfile(providerUserId);
    final user = app.repo.userById(providerUserId);
    if (profile == null || user == null) {
      return const Scaffold(
          body: EmptyState(icon: Icons.person_off, title: 'Provider not found'));
    }
    final company = app.repo.companyProfile(providerUserId);
    final services = app.repo.servicesByProvider(providerUserId);
    final reviews = app.repo.reviewsForTarget(providerUserId);
    final media = app.repo.allMediaForProvider(providerUserId);
    final similar = app.ai.similarProviders(profile);
    final me = app.me;
    final isCustomer = me?.role == UserRole.customer;

    return Scaffold(
      appBar: AppBar(
        title: Text(user.name),
        actions: [
          if (isCustomer)
            IconButton(
              icon: Icon(
                app.repo.isFavorite(me!.id, providerUserId)
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: app.repo.isFavorite(me.id, providerUserId)
                    ? AppTheme.danger
                    : null,
              ),
              onPressed: () => app.toggleFavorite(providerUserId),
            ),
        ],
      ),
      bottomNavigationBar: isCustomer
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppTheme.cardBorder)),
                ),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        final thread =
                            app.repo.threadBetween(me!.id, providerUserId);
                        app.touch();
                        context.push('/chat/${thread.id}');
                      },
                      icon: const Icon(Icons.chat_bubble_outline, size: 18),
                      label: const Text('Chat'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: services.isEmpty
                            ? null
                            : () => context
                                .push('/book/$providerUserId'),
                        icon: Icon(
                            profile.instantBooking
                                ? Icons.bolt
                                : Icons.request_quote_outlined,
                            size: 18),
                        label: Text(profile.instantBooking
                            ? 'Book now'
                            : 'Request quote'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---------------- Header ----------------
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UserAvatar(name: user.name, radius: 34),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(user.name,
                                        style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                  if (profile.isVerified) ...[
                                    const SizedBox(width: 6),
                                    const VerifiedBadge(),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(profile.headline,
                                  style: const TextStyle(
                                      color: AppTheme.textSecondary)),
                              const SizedBox(height: 6),
                              RatingStars(
                                  rating: profile.rating,
                                  count: profile.reviewCount,
                                  size: 18),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _stat('${profile.completedJobs}', 'jobs done'),
                        _stat('${profile.yearsExperience} yrs', 'experience'),
                        _stat('${(profile.responseRate * 100).round()}%',
                            'response rate'),
                        _stat('~${profile.responseMinutes}m', 'reply time'),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(profile.bio, style: const TextStyle(height: 1.5)),
                    if (company != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.business,
                                color: AppTheme.navy, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${company.legalName} · team of ${company.teamSize} · since ${company.foundedYear}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final s in profile.skills)
                          Chip(
                              label: Text(s,
                                  style: const TextStyle(fontSize: 12)),
                              visualDensity: VisualDensity.compact),
                      ],
                    ),
                    if (profile.certifications.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final c in profile.certifications)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.workspace_premium,
                                  size: 16, color: AppTheme.success),
                              const SizedBox(width: 6),
                              Expanded(
                                  child: Text(c,
                                      style: const TextStyle(fontSize: 13))),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 16, color: AppTheme.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(profile.serviceArea,
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary)),
                        ),
                        const Icon(Icons.schedule,
                            size: 16, color: AppTheme.textSecondary),
                        const SizedBox(width: 6),
                        Text(profile.workingHours,
                            style: const TextStyle(
                                fontSize: 13, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // ---------------- Services ----------------
            const SectionHeader(title: 'Services & pricing'),
            for (final svc in services)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(svc.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(svc.description,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          svc.fixedPrice
                              ? money.format(svc.price)
                              : '${money.format(svc.price)}/hr',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy),
                        ),
                        if (svc.instantBooking)
                          const Text('Instant',
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.success)),
                      ],
                    ),
                    onTap: isCustomer
                        ? () => context
                            .push('/book/$providerUserId?service=${svc.id}')
                        : null,
                  ),
                ),
              ),
            // ---------------- Portfolio ----------------
            if (media.isNotEmpty) ...[
              const SectionHeader(title: 'Portfolio'),
              SizedBox(
                height: 170,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: media.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final m = media[i];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 220,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              m.url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: AppTheme.navy.withValues(alpha: 0.08),
                                child: const Icon(Icons.image,
                                    color: AppTheme.navy, size: 40),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                color: Colors.black.withValues(alpha: 0.55),
                                child: Text(
                                  '${m.isBeforeAfter ? '↔ Before/After · ' : ''}${m.caption}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 11.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            // ---------------- Reviews ----------------
            SectionHeader(title: 'Reviews (${reviews.length})'),
            if (reviews.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No reviews yet.'),
                ),
              ),
            for (final r in reviews.take(5)) _ReviewTile(review: r),
            // ---------------- Similar ----------------
            if (similar.isNotEmpty) ...[
              const SectionHeader(title: 'Similar pros'),
              const AiCard(
                title: 'Suggested by AI',
                child: Text(
                    'Based on overlapping categories, skills and price range.',
                    style: TextStyle(fontSize: 12.5)),
              ),
              const SizedBox(height: 10),
              for (final p in similar)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ProviderCard(profile: p, compact: true),
                ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final author = app.repo.userById(review.authorUserId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(name: author?.name ?? '?', radius: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(author?.name ?? 'Customer',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  RatingStars(rating: review.overall),
                  const SizedBox(width: 8),
                  Text(relativeTime(review.createdAt),
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
              const SizedBox(height: 8),
              Text(review.comment, style: const TextStyle(height: 1.4)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _dim('Quality', review.quality),
                  _dim('Punctuality', review.punctuality),
                  _dim('Communication', review.communication),
                  _dim('Professionalism', review.professionalism),
                  _dim('Value', review.value),
                ],
              ),
              if (review.providerReply != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('Reply: ${review.providerReply}',
                      style: const TextStyle(fontSize: 13)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _dim(String label, double value) {
    return Text('$label ${value.toStringAsFixed(1)}',
        style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary));
  }
}
