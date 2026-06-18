import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Inbox: all chat threads for the signed-in user.
class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final threads = app.repo.threadsFor(me.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: CenteredContent(
        child: threads.isEmpty
            ? const EmptyState(
                icon: Icons.chat_bubble_outline,
                title: 'No conversations yet',
                subtitle:
                    'Chats with pros and customers will appear here.')
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: threads.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, i) {
                  final t = threads[i];
                  final other = app.repo.userById(t.otherUserId(me.id));
                  final unread = app.repo
                      .messagesIn(t.id)
                      .where((m) => !m.read && m.senderUserId != me.id)
                      .length;
                  return Card(
                    child: ListTile(
                      onTap: () => context.push('/chat/${t.id}'),
                      leading: UserAvatar(name: other?.name ?? '?', radius: 22),
                      title: Text(other?.name ?? 'User',
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(t.lastMessagePreview,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(relativeTime(t.lastMessageAt),
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary)),
                          if (unread > 0)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.amber,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text('$unread',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800)),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// One-to-one conversation with AI safety moderation and (for providers)
/// AI-suggested reply drafts.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.threadId});

  final String threadId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  void _send(AppState app, ChatThread thread) {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final msg = app.sendChat(thread, text);
    _input.clear();
    if (msg.flaggedByAi && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '⚠️ ${msg.aiFlagReason}. Keeping payments in-app protects you both.')));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final me = app.me!;
    final thread = app.repo.threadById(widget.threadId);
    if (thread == null) {
      return const Scaffold(
          body:
              EmptyState(icon: Icons.error_outline, title: 'Chat not found'));
    }
    final other = app.repo.userById(thread.otherUserId(me.id));
    final messages = app.repo.messagesIn(thread.id);
    for (final m in messages) {
      if (m.senderUserId != me.id) m.read = true;
    }
    final isProvider =
        me.role == UserRole.provider || me.role == UserRole.company;
    final lastFromOther = messages
        .where((m) => m.senderUserId != me.id)
        .lastOrNull;
    final myProfile = app.repo.providerProfile(me.id);
    final drafts = isProvider && lastFromOther != null && myProfile != null
        ? app.ai.responseDrafts(lastFromOther.text, myProfile)
        : <String>[];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            UserAvatar(name: other?.name ?? '?', radius: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(other?.name ?? 'Chat',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          if (thread.bookingId != null)
            TextButton(
              onPressed: () => context.push('/bookings/${thread.bookingId}'),
              child: const Text('View booking'),
            ),
        ],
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
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final m = messages[i];
                    final mine = m.senderUserId == me.id;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        constraints: const BoxConstraints(maxWidth: 460),
                        decoration: BoxDecoration(
                          color: mine ? AppTheme.navy : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(mine ? 16 : 4),
                            bottomRight: Radius.circular(mine ? 4 : 16),
                          ),
                          border: mine
                              ? null
                              : Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              m.text,
                              style: TextStyle(
                                  color: mine
                                      ? Colors.white
                                      : AppTheme.textPrimary,
                                  height: 1.35),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (m.flaggedByAi)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 4),
                                    child: Icon(Icons.shield_outlined,
                                        size: 12, color: AppTheme.amber),
                                  ),
                                Text(
                                  timeOnly.format(m.at),
                                  style: TextStyle(
                                      fontSize: 10.5,
                                      color: mine
                                          ? Colors.white70
                                          : AppTheme.textSecondary),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (drafts.isNotEmpty)
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      const Center(
                          child: Icon(Icons.auto_awesome,
                              size: 16, color: AppTheme.aiPurple)),
                      const SizedBox(width: 6),
                      for (final d in drafts)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(
                                d.length > 44 ? '${d.substring(0, 44)}…' : d,
                                style: const TextStyle(fontSize: 12)),
                            onPressed: () =>
                                setState(() => _input.text = d),
                          ),
                        ),
                    ],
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
                          onSubmitted: (_) => _send(app, thread),
                          decoration: const InputDecoration(
                              hintText: 'Type a message…'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () => _send(app, thread),
                        style: FilledButton.styleFrom(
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
