import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Support center: AI support assistant, tickets and disputes.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _question = TextEditingController();
  String? _aiAnswer;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final tickets = app.repo.ticketsFor(me.id);
    final disputes = app.repo.disputesFor(me.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Support & disputes')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AiCard(
              title: 'Ask the AI support assistant',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'Instant answers about refunds, cancellations, verification, payouts, disputes and fees.',
                      style: TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _question,
                          onSubmitted: (_) => _ask(app),
                          decoration: const InputDecoration(
                              hintText: 'e.g. "When do I get my refund?"'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.aiPurple),
                        onPressed: () => _ask(app),
                        child: const Text('Ask'),
                      ),
                    ],
                  ),
                  if (_aiAnswer != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(_aiAnswer!,
                          style: const TextStyle(fontSize: 13.5, height: 1.45)),
                    ),
                  ],
                ],
              ),
            ),
            SectionHeader(
              title: 'My tickets',
              actionLabel: 'New ticket',
              onAction: () => _newTicket(app),
            ),
            if (tickets.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No support tickets'))),
            for (final t in tickets)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ExpansionTile(
                    title: Text(t.subject,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(shortDate.format(t.createdAt)),
                    trailing: StatusChip(
                      label: t.status.name,
                      color: t.status == TicketStatus.resolved ||
                              t.status == TicketStatus.closed
                          ? AppTheme.success
                          : AppTheme.amber,
                    ),
                    childrenPadding: const EdgeInsets.all(16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.body),
                      if (t.agentReply != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('Support: ${t.agentReply}',
                              style: const TextStyle(fontSize: 13)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            const SectionHeader(title: 'Disputes'),
            if (disputes.isEmpty)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                          'No disputes. Open one from a booking if something went wrong.'))),
            for (final d in disputes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading:
                        const Icon(Icons.gavel_outlined, color: AppTheme.danger),
                    title: Text('Booking ${d.bookingId}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(d.reason,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: StatusChip(
                      label: d.status.name,
                      color: d.status == DisputeStatus.resolved
                          ? AppTheme.success
                          : AppTheme.amber,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _ask(AppState app) {
    if (_question.text.trim().isEmpty) return;
    setState(() => _aiAnswer = app.ai.supportAnswer(_question.text));
    app.repo.logAi('support_assistant', _question.text, _aiAnswer!,
        userId: app.me?.id);
  }

  void _newTicket(AppState app) {
    final subject = TextEditingController();
    final body = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New support ticket'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: subject,
                decoration: const InputDecoration(labelText: 'Subject')),
            const SizedBox(height: 10),
            TextField(
                controller: body,
                maxLines: 4,
                decoration:
                    const InputDecoration(labelText: 'Describe the issue')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (subject.text.trim().isEmpty) return;
              app.openTicket(subject.text.trim(), body.text.trim());
              Navigator.pop(context);
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}
