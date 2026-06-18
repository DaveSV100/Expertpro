import 'dart:math';

import '../data/repositories.dart';
import '../models/models.dart';

/// AI engine for ExpertPro.
///
/// This implementation is a deterministic on-device heuristic engine so the
/// MVP works fully offline. Every method is shaped so it can be re-pointed at
/// a hosted LLM (e.g. the Claude API) behind the same interface: the inputs
/// are plain text/domain objects and the outputs are plain results, and every
/// call is recorded to `ai_activity_logs`.
class AiService {
  AiService(this._repo);

  final Repositories _repo;

  // Keyword → category knowledge base powering semantic search and the
  // assistant's intent detection.
  static const Map<String, List<String>> _categorySignals = {
    'cat-plumbing': ['leak', 'pipe', 'drain', 'clog', 'water heater', 'faucet', 'toilet', 'sink', 'dripping', 'sewer', 'water stain', 'flood', 'plumb'],
    'cat-electrical': ['outlet', 'breaker', 'panel', 'wiring', 'light', 'ev charger', 'tesla', 'electric', 'sparks', 'power out', 'dimmer', 'ceiling fan'],
    'cat-hvac': ['ac', 'a/c', 'air condition', 'heater', 'furnace', 'cooling', 'heating', 'thermostat', 'hvac', 'warm air', 'mini split', 'heat pump'],
    'cat-cleaning': ['clean', 'maid', 'deep clean', 'move out', 'dust', 'janitorial', 'office clean', 'spotless'],
    'cat-carpentry': ['shelf', 'shelving', 'built-in', 'deck', 'door', 'cabinet build', 'wood', 'trim', 'carpenter', 'handyman', 'bookshel'],
    'cat-painting': ['paint', 'wall color', 'repaint', 'wallpaper', 'accent wall', 'cabinet refinish'],
    'cat-it': ['wifi', 'wi-fi', 'internet', 'network', 'router', 'computer', 'smart home', 'camera', 'printer', 'laptop', 'slow connection', 'dropping'],
    'cat-appliance': ['washer', 'dryer', 'fridge', 'refrigerator', 'oven', 'dishwasher', 'microwave', 'appliance', 'not spinning', 'not heating', 'ice maker'],
    'cat-landscaping': ['lawn', 'garden', 'yard', 'tree', 'grass', 'sprinkler', 'landscap', 'mow', 'hedge'],
    'cat-engineering': ['inspection', 'structural', 'engineer', 'cad', 'blueprint', 'report', 'foundation', 'load calc'],
  };

  static const List<String> _abusiveTerms = [
    'scam', 'garbage people', 'idiot', 'stupid', 'fraud', 'hate you', 'worthless',
  ];
  static const List<String> _offPlatformTerms = [
    'pay me cash outside', 'venmo me directly', 'off the app', 'avoid the fee',
  ];

  // ---------------- Semantic search ----------------

  /// Scores how well [query] matches a category using the signal lexicon.
  Map<String, double> categoryScores(String query) {
    final q = query.toLowerCase();
    final scores = <String, double>{};
    _categorySignals.forEach((catId, signals) {
      var score = 0.0;
      for (final s in signals) {
        if (q.contains(s)) score += s.split(' ').length.toDouble();
      }
      final cat = _repo.categoryById(catId);
      if (cat != null && q.contains(cat.name.toLowerCase())) score += 2;
      if (score > 0) scores[catId] = score;
    });
    return scores;
  }

  /// Natural-language provider search. Combines category signal matching,
  /// service text matching, AI tags, and quality signals into one ranking.
  List<ProviderProfile> semanticSearch(String query, {String? userId}) {
    final q = query.toLowerCase().trim();
    final catScores = categoryScores(q);
    final ranked = <ProviderProfile, double>{};

    for (final p in _repo.allProviders()) {
      var score = 0.0;
      for (final catId in p.categoryIds) {
        score += (catScores[catId] ?? 0) * 3;
      }
      final user = _repo.userById(p.userId);
      if (user != null && q.isNotEmpty && user.name.toLowerCase().contains(q)) {
        score += 10;
      }
      if (q.isNotEmpty && p.headline.toLowerCase().contains(q)) score += 5;
      for (final svc in _repo.servicesByProvider(p.userId)) {
        if (q.isNotEmpty &&
            (svc.title.toLowerCase().contains(q) ||
                svc.description.toLowerCase().contains(q))) {
          score += 4;
        }
        for (final tag in svc.aiTags) {
          if (q.contains(tag)) score += 2;
        }
      }
      for (final skill in p.skills) {
        if (q.contains(skill.toLowerCase())) score += 2;
      }
      if (score > 0 || q.isEmpty) {
        // Quality boost so great providers float up among equals.
        score += p.rating + (p.isVerified ? 1.5 : 0) + (p.featured ? 1 : 0);
        ranked[p] = score;
      }
    }

    final result = ranked.keys.toList()
      ..sort((a, b) => ranked[b]!.compareTo(ranked[a]!));
    _repo.logAi('semantic_search', query,
        'Returned ${result.length} providers', userId: userId);
    return result;
  }

  // ---------------- Smart matching ----------------

  /// Smart provider matching weighing need, budget, urgency, rating,
  /// verification and availability.
  List<ProviderProfile> smartMatch({
    required String need,
    double? maxHourlyBudget,
    bool urgent = false,
    DateTime? when,
    String? userId,
  }) {
    final candidates = semanticSearch(need, userId: userId);
    final scored = <ProviderProfile, double>{};
    for (final p in candidates.take(12)) {
      var score = (12 - candidates.indexOf(p)).toDouble();
      if (maxHourlyBudget != null) {
        score += p.hourlyRate <= maxHourlyBudget ? 4 : -3;
      }
      if (urgent) {
        score += p.responseMinutes <= 30 ? 4 : (p.responseMinutes <= 60 ? 1 : -2);
        if (p.instantBooking) score += 2;
      }
      if (when != null && _repo.isAvailableOn(p.userId, when)) score += 3;
      score += p.completionRate * 2;
      scored[p] = score;
    }
    final result = scored.keys.toList()
      ..sort((a, b) => scored[b]!.compareTo(scored[a]!));
    _repo.logAi('smart_match', need, 'Top match: ${result.firstOrNull?.userId}',
        userId: userId);
    return result;
  }

  /// Recommendation engine: providers similar to [profile].
  List<ProviderProfile> similarProviders(ProviderProfile profile, {int limit = 4}) {
    final others = _repo.allProviders().where((p) => p.userId != profile.userId);
    final scored = <ProviderProfile, double>{};
    for (final p in others) {
      var score = 0.0;
      score += p.categoryIds.toSet().intersection(profile.categoryIds.toSet()).length * 5.0;
      score += p.skills.toSet().intersection(profile.skills.toSet()).length * 2.0;
      score -= (p.hourlyRate - profile.hourlyRate).abs() / 50;
      score += p.rating;
      if (score > 0) scored[p] = score;
    }
    final result = scored.keys.toList()
      ..sort((a, b) => scored[b]!.compareTo(scored[a]!));
    return result.take(limit).toList();
  }

  /// Personalized home recommendations from booking history and preferences.
  List<ProviderProfile> recommendedFor(String customerUserId, {int limit = 6}) {
    final prefs = _repo.customerProfile(customerUserId)?.preferredCategoryIds ?? [];
    final bookedCats = _repo
        .bookingsForCustomer(customerUserId)
        .map((b) => _repo.serviceById(b.serviceId)?.categoryId)
        .whereType<String>()
        .toSet();
    final interest = {...prefs, ...bookedCats};
    final scored = <ProviderProfile, double>{};
    for (final p in _repo.allProviders()) {
      var score = p.rating + (p.isVerified ? 1 : 0);
      score += p.categoryIds.toSet().intersection(interest).length * 3;
      if (p.featured) score += 1;
      scored[p] = score;
    }
    final result = scored.keys.toList()
      ..sort((a, b) => scored[b]!.compareTo(scored[a]!));
    return result.take(limit).toList();
  }

  // ---------------- Customer assistant ----------------

  /// Conversational assistant: classifies the described problem, explains the
  /// likely cause, and recommends a category + top providers.
  AiAssistantTurn assistantReply(String userText, {String? userId}) {
    final scores = categoryScores(userText);
    if (scores.isEmpty) {
      const reply =
          'I can help you find the right pro. Could you describe the problem in a bit more detail? '
          'For example: what\'s broken or needed, where it is in your home or business, and how urgent it feels.';
      _repo.logAi('assistant', userText, 'clarifying question', userId: userId);
      return AiAssistantTurn(fromUser: false, text: reply, at: DateTime.now());
    }
    final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final category = _repo.categoryById(best.key)!;
    final matches = smartMatch(need: userText, userId: userId).take(3).toList();
    final urgent = _looksUrgent(userText);

    final b = StringBuffer();
    b.write('That sounds like a **${category.name}** job. ');
    if (urgent) {
      b.write('Based on what you described, I\'d treat this as urgent — '
          'delays can make it worse or more expensive. ');
    }
    if (matches.isNotEmpty) {
      b.write('Here are the best-matched pros near you:\n');
      for (final m in matches) {
        final u = _repo.userById(m.userId);
        b.write('\n• ${u?.name} — ${m.rating.toStringAsFixed(1)}★, '
            '${m.isVerified ? 'verified, ' : ''}'
            'responds in ~${m.responseMinutes} min, from \$${m.hourlyRate.toStringAsFixed(0)}/hr');
      }
      b.write('\n\nTap a provider below to view their profile, or ask me anything else.');
    } else {
      b.write('I couldn\'t find available pros for this right now — try browsing the ${category.name} category.');
    }

    _repo.logAi('assistant', userText,
        'Category ${category.id}, ${matches.length} matches', userId: userId);
    return AiAssistantTurn(
      fromUser: false,
      text: b.toString(),
      at: DateTime.now(),
      suggestedProviderIds: matches.map((m) => m.userId).toList(),
      suggestedCategoryId: category.id,
    );
  }

  bool _looksUrgent(String text) {
    const urgentSignals = ['urgent', 'asap', 'emergency', 'leaking', 'flood', 'sparks', 'no power', 'no water', 'today', 'right now', 'growing', 'spreading'];
    final t = text.toLowerCase();
    return urgentSignals.any(t.contains);
  }

  // ---------------- Generation helpers ----------------

  /// AI-generated service summary from a raw customer request.
  String summarizeRequest(String description, {String? userId}) {
    final clean = description.trim().replaceAll(RegExp(r'\s+'), ' ');
    final scores = categoryScores(clean);
    final cat = scores.isEmpty
        ? null
        : _repo.categoryById(
            scores.entries.reduce((a, b) => a.value >= b.value ? a : b).key);
    final urgency = _looksUrgent(clean) ? 'Urgent. ' : '';
    final first = clean.split(RegExp(r'[.!?]')).first.trim();
    final summary =
        '$urgency${cat != null ? '${cat.name} request: ' : ''}$first.';
    _repo.logAi('booking_summary', description, summary, userId: userId);
    return summary;
  }

  /// AI-assisted quote draft for a provider responding to a request.
  ({double amount, String scope, String duration}) draftQuote(
      Booking booking, ProviderProfile provider) {
    final svc = _repo.serviceById(booking.serviceId);
    final base = svc != null && svc.price > 0 ? svc.price : provider.hourlyRate * 4;
    final complexityWords = ['custom', 'full', 'whole', 'large', 'commercial', 'two', 'three'];
    final desc = booking.description.toLowerCase();
    final complexity =
        complexityWords.where(desc.contains).length * 0.15 + 1.0;
    final amount = (base * complexity / 10).round() * 10.0;
    final scope =
        'Scope based on the request: ${summarizeRequest(booking.description)} '
        'Includes labor, standard materials, site protection and clean-up. '
        'Any change in scope will be re-quoted before work continues.';
    final duration = amount > 1500
        ? '2–4 days'
        : amount > 500
            ? '1 day'
            : '2–4 hours';
    _repo.logAi('quote_draft', booking.description,
        'Drafted \$${amount.toStringAsFixed(0)}', userId: provider.userId);
    return (amount: amount, scope: scope, duration: duration);
  }

  /// Profile quality score + improvement tips for the provider AI assistant.
  ({int score, List<String> tips}) profileAdvice(ProviderProfile p) {
    var score = 0;
    final tips = <String>[];
    void check(bool ok, int pts, String tip) {
      if (ok) {
        score += pts;
      } else {
        tips.add(tip);
      }
    }

    check(p.bio.length >= 80, 20, 'Expand your bio to at least 2–3 sentences — explain your specialty and what makes you different.');
    check(p.skills.length >= 3, 15, 'List at least 3 skills so search and matching can find you.');
    check(p.certifications.isNotEmpty, 15, 'Add certifications or licenses — verified credentials get 2.3x more bookings.');
    check(p.isVerified, 15, 'Complete identity verification to earn the trusted badge.');
    check(_repo.allMediaForProvider(p.userId).isNotEmpty, 15, 'Add portfolio photos — before/after shots convert best.');
    check(p.hourlyRate > 0, 10, 'Set your pricing so customers can compare and book instantly.');
    check(p.headline.isNotEmpty, 10, 'Write a headline, e.g. "Master Plumber · Same-day service".');
    return (score: score, tips: tips);
  }

  /// Suggested chat reply drafts for providers.
  List<String> responseDrafts(String customerMessage, ProviderProfile p) {
    final urgent = _looksUrgent(customerMessage);
    return [
      'Thanks for reaching out! I can take a look at this${urgent ? ' today — it sounds time-sensitive' : ' this week'}. Could you share a photo of the issue?',
      'Hi! Based on what you described, my rate would start at \$${p.hourlyRate.toStringAsFixed(0)}/hr${p.calloutFee > 0 ? ' plus a \$${p.calloutFee.toStringAsFixed(0)} callout fee' : ''}. Want me to send a formal quote?',
      'Happy to help. What times work for you this week? I have openings ${urgent ? 'as early as today' : 'starting tomorrow'}.',
    ];
  }

  /// Pricing suggestion comparing the provider to peers in their categories.
  String? pricingSuggestion(ProviderProfile p) {
    final peers = _repo
        .allProviders()
        .where((o) =>
            o.userId != p.userId &&
            o.categoryIds.toSet().intersection(p.categoryIds.toSet()).isNotEmpty)
        .toList();
    if (peers.isEmpty || p.hourlyRate == 0) return null;
    final avg = peers.map((o) => o.hourlyRate).reduce((a, b) => a + b) / peers.length;
    final diff = (p.hourlyRate - avg) / avg;
    if (diff > 0.25) {
      return 'Your rate (\$${p.hourlyRate.toStringAsFixed(0)}/hr) is ${(diff * 100).round()}% above similar pros (avg \$${avg.toStringAsFixed(0)}). Strong profiles can sustain this — make sure your portfolio and reviews justify the premium.';
    }
    if (diff < -0.25) {
      return 'Your rate (\$${p.hourlyRate.toStringAsFixed(0)}/hr) is ${(-diff * 100).round()}% below similar pros (avg \$${avg.toStringAsFixed(0)}). You may be leaving money on the table — consider raising it.';
    }
    return 'Your rate is well-positioned: within ±25% of similar pros (market avg \$${avg.toStringAsFixed(0)}/hr).';
  }

  // ---------------- Trust, risk & moderation ----------------

  /// Moderation for chat/reviews: abusive content, spam, off-platform pushes.
  ({bool flagged, String? reason}) moderate(String text) {
    final t = text.toLowerCase();
    for (final term in _abusiveTerms) {
      if (t.contains(term)) {
        return (flagged: true, reason: 'Possible abusive content ("$term")');
      }
    }
    for (final term in _offPlatformTerms) {
      if (t.contains(term)) {
        return (flagged: true, reason: 'Possible off-platform payment attempt');
      }
    }
    final caps = text.replaceAll(RegExp(r'[^A-Z]'), '').length;
    if (text.length > 20 && caps / text.length > 0.6) {
      return (flagged: true, reason: 'Possible spam (excessive caps)');
    }
    return (flagged: false, reason: null);
  }

  /// Trust/risk scoring from behavioral signals.
  RiskSignal riskFor(String userId) {
    final reasons = <String>[];
    var score = 0.1;
    final asCustomer = _repo.bookingsForCustomer(userId);
    final asProvider = _repo.bookingsForProvider(userId);
    final all = [...asCustomer, ...asProvider];
    final cancelled =
        all.where((b) => b.status == BookingStatus.cancelled).length;
    final disputed =
        all.where((b) => b.status == BookingStatus.disputed).length;
    if (all.isNotEmpty && cancelled / all.length > 0.3) {
      score += 0.3;
      reasons.add('High cancellation rate (${(cancelled / all.length * 100).round()}%)');
    }
    if (disputed > 0) {
      score += 0.25 * disputed;
      reasons.add('$disputed open or past dispute(s)');
    }
    final failedPayments = _repo
        .paymentsForUser(userId)
        .where((p) => p.status == PaymentStatus.failed)
        .length;
    if (failedPayments > 0) {
      score += 0.2;
      reasons.add('$failedPayments failed payment(s)');
    }
    final profile = _repo.providerProfile(userId);
    if (profile != null && profile.responseRate < 0.8 && profile.reviewCount > 10) {
      score += 0.15;
      reasons.add('Low response rate (${(profile.responseRate * 100).round()}%)');
    }
    if (reasons.isEmpty) reasons.add('No risk indicators detected');
    return RiskSignal(userId: userId, score: min(score, 1.0), reasons: reasons);
  }

  /// AI tagging for portfolio/service text.
  List<String> suggestTags(String text) {
    final t = text.toLowerCase();
    final tags = <String>{};
    _categorySignals.forEach((catId, signals) {
      for (final s in signals) {
        if (t.contains(s)) tags.add(s);
      }
    });
    return tags.take(6).toList();
  }

  /// Notification digest for the bell screen header.
  String notificationDigest(List<AppNotification> items) {
    if (items.isEmpty) return 'You\'re all caught up.';
    final unread = items.where((n) => !n.read).length;
    final kinds = <NotificationKind, int>{};
    for (final n in items.take(15)) {
      kinds[n.kind] = (kinds[n.kind] ?? 0) + 1;
    }
    final parts = kinds.entries
        .map((e) => '${e.value} ${e.key.name}')
        .take(3)
        .join(', ');
    return '$unread unread · recent activity: $parts.';
  }

  /// Support assistant for common questions (FAQ-style intent matching).
  String supportAnswer(String question) {
    final q = question.toLowerCase();
    if (q.contains('refund')) {
      return 'Refunds are issued to your original payment method within 3–5 business days after a cancellation or resolved dispute. You can track the status under Payments.';
    }
    if (q.contains('cancel')) {
      return 'You can cancel a booking from its details screen. Cancelling more than 24h before the appointment is free; within 24h a fee may apply depending on the provider\'s policy.';
    }
    if (q.contains('verif')) {
      return 'To get verified, submit a government ID plus any trade licenses or insurance certificates from Settings → Verification. Review usually takes 1–2 business days.';
    }
    if (q.contains('payout') || q.contains('paid')) {
      return 'Provider payouts are released once the customer marks the job complete (or automatically 48h after completion). Transfers arrive in 1–2 business days.';
    }
    if (q.contains('dispute')) {
      return 'Open a dispute from the booking details screen within 7 days of the job. Our resolution team reviews evidence from both sides and typically resolves within 72 hours.';
    }
    if (q.contains('fee')) {
      return 'ExpertPro charges customers a 10% service fee per booking, which covers payment protection, support and the platform. Providers keep 90% of their quoted price.';
    }
    return 'I can help with refunds, cancellations, verification, payouts, disputes and fees — or describe your issue and I\'ll open a support ticket for our team.';
  }
}
