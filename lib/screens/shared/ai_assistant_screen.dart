import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/provider_card.dart';

/// Conversational AI assistant.
/// Customers: describe a problem → category + provider recommendations.
/// Providers/companies: profile coaching, pricing advice and lead tips.
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  AiAssistantSession? _session;

  AiAssistantSession _ensureSession(AppState app) {
    if (_session != null) return _session!;
    _session = AiAssistantSession(
      id: app.repo.db.nextId('aas'),
      userId: app.me!.id,
      startedAt: DateTime.now(),
    );
    app.repo.db.aiAssistantSessions.add(_session!);
    final isProvider = app.me!.role == UserRole.provider ||
        app.me!.role == UserRole.company;
    _session!.turns.add(AiAssistantTurn(
      fromUser: false,
      text: isProvider
          ? 'Hi ${app.me!.name.split(' ').first}! I\'m your business assistant. I can review your profile quality, suggest pricing, draft replies to customers and help you win more jobs. Try "review my profile" or "is my pricing right?".'
          : 'Hi ${app.me!.name.split(' ').first}! Describe what you need done — in your own words — and I\'ll figure out the service category, urgency, and the best pros for the job. For example: "there\'s a water stain growing on my ceiling".',
      at: DateTime.now(),
    ));
    return _session!;
  }

  void _send(AppState app) {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final session = _ensureSession(app);
    session.turns
        .add(AiAssistantTurn(fromUser: true, text: text, at: DateTime.now()));
    _input.clear();

    final isProvider = app.me!.role == UserRole.provider ||
        app.me!.role == UserRole.company;
    final AiAssistantTurn reply;
    if (isProvider) {
      reply = _providerReply(app, text);
    } else {
      reply = app.ai.assistantReply(text, userId: app.me!.id);
    }
    session.turns.add(reply);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  AiAssistantTurn _providerReply(AppState app, String text) {
    final t = text.toLowerCase();
    final profile = app.repo.providerProfile(app.me!.id)!;
    String reply;
    if (t.contains('profile') || t.contains('improve')) {
      final advice = app.ai.profileAdvice(profile);
      final tips = advice.tips.isEmpty
          ? '\n\nYour profile covers all the essentials — keep your portfolio fresh to stay ahead.'
          : '\n\nTop improvements:\n${advice.tips.map((tip) => '• $tip').join('\n')}';
      reply = 'Your profile quality score is ${advice.score}/100.$tips';
    } else if (t.contains('pric') || t.contains('rate') || t.contains('charge')) {
      reply = app.ai.pricingSuggestion(profile) ??
          'Set an hourly rate first and I can benchmark you against similar pros.';
    } else if (t.contains('lead') || t.contains('job') || t.contains('booking')) {
      final pending = app.repo
          .bookingsForProvider(app.me!.id)
          .where((b) => b.status == BookingStatus.pendingQuote)
          .length;
      reply = pending > 0
          ? 'You have $pending quote request(s) waiting. Fast replies win jobs — pros responding within 30 minutes are 3x more likely to be hired. Want me to draft a quote? Open the request and tap "Send quote (AI-assisted)".'
          : 'No pending leads right now. To get more: complete verification, add portfolio photos and keep your response time low. Featured listings also boost visibility ~40%.';
    } else if (t.contains('reply') || t.contains('respond') || t.contains('message')) {
      reply =
          'When you open any chat, I\'ll suggest reply drafts above the keyboard based on the customer\'s message and your pricing. Tap one to use it, then edit before sending.';
    } else {
      reply =
          'I can help with: "review my profile", "is my pricing right?", "how do I get more leads?", or "help me reply to customers". What would you like?';
    }
    app.repo.logAi('provider_assistant', text, reply, userId: app.me!.id);
    return AiAssistantTurn(fromUser: false, text: reply, at: DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final session = _ensureSession(app);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppTheme.aiPurple, size: 20),
            SizedBox(width: 8),
            Text('AI Assistant'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: session.turns.length,
                  itemBuilder: (context, i) {
                    final turn = session.turns[i];
                    return Column(
                      crossAxisAlignment: turn.fromUser
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        Align(
                          alignment: turn.fromUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(13),
                            constraints: const BoxConstraints(maxWidth: 520),
                            decoration: BoxDecoration(
                              color: turn.fromUser
                                  ? AppTheme.navy
                                  : AppTheme.aiPurple.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(16),
                              border: turn.fromUser
                                  ? null
                                  : Border.all(
                                      color: AppTheme.aiPurple
                                          .withValues(alpha: 0.2)),
                            ),
                            child: Text(
                              turn.text.replaceAll('**', ''),
                              style: TextStyle(
                                color: turn.fromUser
                                    ? Colors.white
                                    : AppTheme.textPrimary,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ),
                        // Provider suggestions attached to AI turns
                        for (final pid in turn.suggestedProviderIds)
                          if (app.repo.providerProfile(pid) != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: SizedBox(
                                width: 520,
                                child: ProviderCard(
                                    profile:
                                        app.repo.providerProfile(pid)!,
                                    compact: true),
                              ),
                            ),
                        if (turn.suggestedCategoryId != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ActionChip(
                              avatar: const Icon(Icons.grid_view, size: 16),
                              label: Text(
                                  'Browse ${app.repo.categoryById(turn.suggestedCategoryId)?.name ?? 'category'}'),
                              onPressed: () => context.push(
                                  '/categories/${turn.suggestedCategoryId}'),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          onSubmitted: (_) => _send(app),
                          decoration: const InputDecoration(
                              hintText: 'Describe what you need…'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () => _send(app),
                        style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.aiPurple,
                            minimumSize: const Size(52, 52),
                            padding: EdgeInsets.zero),
                        child: const Icon(Icons.send, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
