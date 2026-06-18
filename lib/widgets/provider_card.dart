import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'common.dart';

/// Marketplace catalog card for a provider — the core browse unit.
class ProviderCard extends StatelessWidget {
  const ProviderCard({super.key, required this.profile, this.compact = false});

  final ProviderProfile profile;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.repo.userById(profile.userId);
    if (user == null) return const SizedBox.shrink();
    final category = app.repo.categoryById(profile.categoryIds.firstOrNull);
    final me = app.auth.currentUser;
    final isCustomer = me?.role == UserRole.customer;
    final fav = isCustomer && app.repo.isFavorite(me!.id, profile.userId);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/providers/${profile.userId}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(name: user.name, radius: compact ? 20 : 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (profile.isVerified) ...[
                              const SizedBox(width: 4),
                              const VerifiedBadge(compact: true),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          profile.headline.isEmpty
                              ? (category?.name ?? 'Service provider')
                              : profile.headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCustomer)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        fav ? Icons.favorite : Icons.favorite_border,
                        color: fav ? AppTheme.danger : AppTheme.textSecondary,
                        size: 20,
                      ),
                      onPressed: () => app.toggleFavorite(profile.userId),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  RatingStars(rating: profile.rating, count: profile.reviewCount),
                  const Spacer(),
                  Text(
                    'from \$${profile.hourlyRate.toStringAsFixed(0)}/hr',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppTheme.navy,
                    ),
                  ),
                ],
              ),
              if (!compact) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (profile.featured)
                      _tag('Featured', AppTheme.amber, Icons.workspace_premium),
                    if (profile.instantBooking)
                      _tag('Instant book', AppTheme.success, Icons.bolt),
                    _tag('~${profile.responseMinutes} min reply', AppTheme.info,
                        Icons.schedule),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}
