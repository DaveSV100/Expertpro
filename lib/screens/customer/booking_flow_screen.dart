import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Multi-step booking flow: service → schedule → details → review & pay.
/// Handles both instant bookings and quote requests.
class BookingFlowScreen extends StatefulWidget {
  const BookingFlowScreen({
    super.key,
    required this.providerUserId,
    this.initialServiceId,
  });

  final String providerUserId;
  final String? initialServiceId;

  @override
  State<BookingFlowScreen> createState() => _BookingFlowScreenState();
}

class _BookingFlowScreenState extends State<BookingFlowScreen> {
  int _step = 0;
  Service? _service;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  Address? _address;
  final _customAddress = TextEditingController();
  final _description = TextEditingController();
  final _notes = TextEditingController();
  final List<String> _attachments = [];
  PaymentMethod _method = PaymentMethod.card;
  final _promo = TextEditingController();
  PromoCode? _appliedPromo;
  String? _promoError;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final provider = app.repo.providerProfile(widget.providerUserId);
    final providerUser = app.repo.userById(widget.providerUserId);
    if (provider == null || providerUser == null) {
      return const Scaffold(
          body: EmptyState(icon: Icons.error_outline, title: 'Provider not found'));
    }
    final services = app.repo.servicesByProvider(widget.providerUserId);
    _service ??= services
            .where((s) => s.id == widget.initialServiceId)
            .firstOrNull ??
        (services.length == 1 ? services.first : null);
    final addresses = app.repo.addressesFor(app.me!.id);
    _address ??= addresses.where((a) => a.isDefault).firstOrNull ??
        addresses.firstOrNull;

    final isInstant = _service?.instantBooking ?? false;
    final steps = isInstant
        ? ['Service', 'Schedule', 'Details', 'Pay']
        : ['Service', 'Schedule', 'Details', 'Review'];

    return Scaffold(
      appBar: AppBar(title: Text('Book ${providerUser.name}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      Expanded(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: i <= _step
                                  ? AppTheme.navy
                                  : AppTheme.cardBorder,
                              child: i < _step
                                  ? const Icon(Icons.check,
                                      size: 14, color: Colors.white)
                                  : Text('${i + 1}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: i <= _step
                                              ? Colors.white
                                              : AppTheme.textSecondary)),
                            ),
                            const SizedBox(height: 4),
                            Text(steps[i],
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: i == _step
                                        ? FontWeight.w700
                                        : FontWeight.w400)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [_buildStep(app, services, addresses, isInstant)],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      if (_step > 0)
                        OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back'),
                        ),
                      const Spacer(),
                      Flexible(
                        child: FilledButton(
                          onPressed: _canContinue()
                              ? () => _next(app, isInstant)
                              : null,
                          child: Text(
                            _step == steps.length - 1
                                ? (isInstant
                                    ? 'Pay ${_totalLabel()}'
                                    : 'Send quote request')
                                : 'Continue',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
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

  String _totalLabel() {
    final s = _service;
    if (s == null) return '';
    final base = s.price * 1.10;
    final total =
        _appliedPromo == null ? base : base - s.price * _appliedPromo!.percentOff / 100;
    return moneyCents.format(total);
  }

  bool _canContinue() {
    return switch (_step) {
      0 => _service != null,
      2 => _description.text.trim().isNotEmpty &&
          (_address != null || _customAddress.text.trim().isNotEmpty),
      _ => true,
    };
  }

  void _next(AppState app, bool isInstant) {
    if (_step < 3) {
      setState(() => _step++);
      return;
    }
    // Final step — create booking (and payment when instant).
    final addressText = _address?.full ?? _customAddress.text.trim();
    final scheduled = DateTime(
        _date.year, _date.month, _date.day, _time.hour, _time.minute);
    final booking = app.createBooking(
      provider: app.repo.providerProfile(widget.providerUserId)!,
      service: _service!,
      type: isInstant ? BookingType.instant : BookingType.quote,
      scheduledAt: scheduled,
      addressText: addressText,
      description: _description.text.trim(),
      notes: _notes.text.trim(),
      attachmentNames: List.of(_attachments),
    );
    if (isInstant) {
      final discount = _appliedPromo == null
          ? 0.0
          : _service!.price * _appliedPromo!.percentOff / 100;
      app.payForBooking(booking, _method,
          promoCode: _appliedPromo?.code, discount: discount);
    }
    if (!mounted) return;
    context.pushReplacement('/bookings/${booking.id}');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(isInstant
          ? 'Booking confirmed and payment secured in escrow ✅'
          : 'Quote request sent — the pro typically replies in ~${app.repo.providerProfile(widget.providerUserId)!.responseMinutes} min'),
    ));
  }

  Widget _buildStep(AppState app, List<Service> services,
      List<Address> addresses, bool isInstant) {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Choose a service',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            for (final s in services)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: RadioListTile<Service>(
                    value: s,
                    groupValue: _service,
                    onChanged: (v) => setState(() => _service = v),
                    title: Text(s.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${s.fixedPrice ? money.format(s.price) : '${money.format(s.price)}/hr'} · ~${s.durationMinutes ~/ 60}h'
                      '${s.instantBooking ? ' · Instant booking' : ' · Quote-based'}',
                    ),
                  ),
                ),
              ),
          ],
        );
      case 1:
        final available =
            app.repo.isAvailableOn(widget.providerUserId, _date);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pick date & time',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Card(
              child: CalendarDatePicker(
                initialDate: _date,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 90)),
                onDateChanged: (d) => setState(() => _date = d),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.access_time),
                title: Text('Time: ${_time.format(context)}'),
                trailing: const Icon(Icons.edit, size: 18),
                onTap: () async {
                  final t = await showTimePicker(
                      context: context, initialTime: _time);
                  if (t != null) setState(() => _time = t);
                },
              ),
            ),
            const SizedBox(height: 8),
            if (!available)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.event_busy, color: AppTheme.danger, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This pro is not available on the selected day — you can still request it, or pick another day.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.event_available,
                        color: AppTheme.success, size: 18),
                    SizedBox(width: 8),
                    Text('Available on this day',
                        style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Job details',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (addresses.isNotEmpty) ...[
              const Text('Address',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final a in addresses)
                RadioListTile<Address>(
                  value: a,
                  groupValue: _address,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (v) => setState(() => _address = v),
                  title: Text('${a.label} — ${a.full}',
                      style: const TextStyle(fontSize: 14)),
                ),
            ],
            TextField(
              controller: _customAddress,
              onChanged: (_) => setState(() {
                if (_customAddress.text.isNotEmpty) _address = null;
              }),
              decoration: const InputDecoration(
                  hintText: 'Or enter a different address',
                  prefixIcon: Icon(Icons.location_on_outlined)),
            ),
            const SizedBox(height: 16),
            const Text('Describe the job *',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            TextField(
              controller: _description,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  hintText:
                      'What needs to be done? Include symptoms, sizes, brands — anything that helps the pro prepare.'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              decoration: const InputDecoration(
                  hintText: 'Access notes (gate codes, pets, parking…)',
                  prefixIcon: Icon(Icons.note_outlined)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() => _attachments
                      .add('photo_${_attachments.length + 1}.jpg')),
                  icon: const Icon(Icons.attach_file, size: 18),
                  label: const Text('Add attachment'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    children: [
                      for (final a in _attachments)
                        Chip(
                          label:
                              Text(a, style: const TextStyle(fontSize: 11)),
                          onDeleted: () =>
                              setState(() => _attachments.remove(a)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (_description.text.trim().length > 12) ...[
              const SizedBox(height: 12),
              AiCard(
                title: 'AI summary (sent to the pro)',
                child: Text(
                  app.ai.summarizeRequest(_description.text),
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ],
        );
      default:
        final s = _service!;
        final fee = s.price * 0.10;
        final discount = _appliedPromo == null
            ? 0.0
            : s.price * _appliedPromo!.percentOff / 100;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isInstant ? 'Review & pay' : 'Review your request',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row('Service', s.title),
                    _row('When',
                        fullDate.format(DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute))),
                    _row('Where',
                        _address?.full ?? _customAddress.text.trim()),
                    _row('Job', _description.text.trim(),
                        maxLines: 3),
                    if (isInstant) ...[
                      const Divider(height: 20),
                      _row('Service price', moneyCents.format(s.price)),
                      _row('Platform fee (10%)', moneyCents.format(fee)),
                      if (discount > 0)
                        _row('Promo ${_appliedPromo!.code}',
                            '−${moneyCents.format(discount)}'),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                          Text(moneyCents.format(s.price + fee - discount),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: AppTheme.navy)),
                        ],
                      ),
                    ] else
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'No payment yet — the pro will reply with a quote you can accept or decline.',
                          style: TextStyle(
                              fontSize: 13, color: AppTheme.textSecondary),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (isInstant) ...[
              const SizedBox(height: 14),
              const Text('Payment method',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final m in [
                PaymentMethod.card,
                PaymentMethod.applePay,
                PaymentMethod.googlePay,
                PaymentMethod.paypal
              ])
                RadioListTile<PaymentMethod>(
                  value: m,
                  groupValue: _method,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (v) => setState(() => _method = v!),
                  title: Text(switch (m) {
                    PaymentMethod.card => '💳 Card ending •••• 4242',
                    PaymentMethod.applePay => ' Apple Pay',
                    PaymentMethod.googlePay => 'G  Google Pay',
                    PaymentMethod.paypal => 'PayPal',
                    PaymentMethod.cash => 'Cash',
                  }),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promo,
                      decoration: InputDecoration(
                        hintText: 'Promo code (try WELCOME10)',
                        errorText: _promoError,
                        prefixIcon: const Icon(Icons.local_offer_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () {
                      final app = context.read<AppState>();
                      final promo = app.repo.validPromo(_promo.text);
                      setState(() {
                        _appliedPromo = promo;
                        _promoError =
                            promo == null ? 'Invalid or expired code' : null;
                      });
                    },
                    child: const Text('Apply'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.lock_outline, size: 14, color: AppTheme.success),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Payment is held securely in escrow and only released to the pro after the job is completed.',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
    }
  }

  Widget _row(String label, String value, {int maxLines = 2}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13.5)),
          ),
        ],
      ),
    );
  }
}
