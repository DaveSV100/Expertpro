import 'enums.dart';

/// Collection: notifications
class AppNotification {
  final String id;
  final String userId;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime at;
  bool read;
  final String? routeTarget;

  AppNotification({
    required this.id,
    required this.userId,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.read = false,
    this.routeTarget,
  });
}

/// Collection: ai_suggestions
class AiSuggestion {
  final String id;
  final String userId;
  final AiSuggestionKind kind;
  final String title;
  final String body;
  final DateTime at;
  bool dismissed;
  bool applied;
  final double confidence;
  final String? targetId;

  AiSuggestion({
    required this.id,
    required this.userId,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.dismissed = false,
    this.applied = false,
    this.confidence = 0.8,
    this.targetId,
  });
}

/// Collection: ai_activity_logs
class AiActivityLog {
  final String id;
  final String feature;
  final String? userId;
  final String input;
  final String output;
  final DateTime at;

  AiActivityLog({
    required this.id,
    required this.feature,
    this.userId,
    required this.input,
    required this.output,
    required this.at,
  });
}

/// Collection: ai_assistant_sessions
class AiAssistantSession {
  final String id;
  final String userId;
  final DateTime startedAt;
  final List<AiAssistantTurn> turns;

  AiAssistantSession({
    required this.id,
    required this.userId,
    required this.startedAt,
    List<AiAssistantTurn>? turns,
  }) : turns = turns ?? [];
}

class AiAssistantTurn {
  final bool fromUser;
  final String text;
  final DateTime at;
  final List<String> suggestedProviderIds;
  final String? suggestedCategoryId;

  AiAssistantTurn({
    required this.fromUser,
    required this.text,
    required this.at,
    this.suggestedProviderIds = const [],
    this.suggestedCategoryId,
  });
}

/// Result of AI trust/risk scoring for a user.
class RiskSignal {
  final String userId;
  final double score; // 0 (safe) … 1 (high risk)
  final List<String> reasons;

  RiskSignal({required this.userId, required this.score, required this.reasons});

  String get level => score < 0.3
      ? 'Low'
      : score < 0.6
          ? 'Medium'
          : 'High';
}
