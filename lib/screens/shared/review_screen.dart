import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Leave a multi-dimension review after a completed booking.
/// Works in both directions: customers review pros, pros review customers.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _comment = TextEditingController();
  final Map<String, double> _scores = {
    'Quality': 5,
    'Punctuality': 5,
    'Communication': 5,
    'Professionalism': 5,
    'Value': 5,
  };

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final booking = app.repo.bookingById(widget.bookingId);
    if (booking == null) {
      return const Scaffold(
          body: EmptyState(icon: Icons.error_outline, title: 'Booking not found'));
    }
    final me = app.me!;
    final targetId = me.id == booking.customerUserId
        ? booking.providerUserId
        : booking.customerUserId;
    final target = app.repo.userById(targetId);

    return Scaffold(
      appBar: AppBar(title: Text('Review ${target?.name ?? ''}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(child: UserAvatar(name: target?.name ?? '?', radius: 32)),
              const SizedBox(height: 10),
              const Center(
                child: Text('How was your experience?',
                    style: TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 20),
              for (final entry in _scores.entries) ...[
                Row(
                  children: [
                    SizedBox(
                        width: 130,
                        child: Text(entry.key,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                    Expanded(
                      child: Slider(
                        value: entry.value,
                        min: 1,
                        max: 5,
                        divisions: 8,
                        label: entry.value.toStringAsFixed(1),
                        onChanged: (v) =>
                            setState(() => _scores[entry.key] = v),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text(entry.value.toStringAsFixed(1),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.amber)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _comment,
                maxLines: 5,
                decoration: const InputDecoration(
                    hintText:
                        'Share details: what was done, how it went, would you recommend them?'),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.auto_awesome, size: 14, color: AppTheme.aiPurple),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Reviews are screened by AI for spam and abusive content before publishing.',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  if (_comment.text.trim().length < 10) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content:
                            Text('Please write at least a short comment.')));
                    return;
                  }
                  final review = Review(
                    id: app.repo.db.nextId('rv'),
                    bookingId: booking.id,
                    authorUserId: me.id,
                    targetUserId: targetId,
                    quality: _scores['Quality']!,
                    punctuality: _scores['Punctuality']!,
                    communication: _scores['Communication']!,
                    professionalism: _scores['Professionalism']!,
                    value: _scores['Value']!,
                    comment: _comment.text.trim(),
                    createdAt: DateTime.now(),
                  );
                  app.submitReview(review);
                  context.pop();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(review.flagged
                          ? 'Thanks! Your review is being checked by our moderation team before publishing.'
                          : 'Review published — thanks for helping the community!')));
                },
                child: const Text('Submit review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
