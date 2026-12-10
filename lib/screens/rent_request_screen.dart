import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/dummy_data.dart';
import '../models/car.dart';
import '../models/extras.dart';
import '../services/photo_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';
import 'chat_detail_screen.dart';
import 'login_screen.dart' show validatePhone;
import '../l10n/tr.dart';

/// Asks a renter for what an owner needs before handing over a vehicle:
/// trip dates, a driving licence and the ID they'll show at pickup. Kept to
/// one short page, filled in from last time, so genuine renters don't drop
/// off half way.
class RentRequestScreen extends StatefulWidget {
  const RentRequestScreen({super.key, required this.car});

  final Car car;

  @override
  State<RentRequestScreen> createState() => _RentRequestScreenState();
}

class _RentRequestScreenState extends State<RentRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AppState _state = AppScope.read(context);
  late final Map<String, dynamic> _last = _state.renterInfo ?? const {};

  late final _name = TextEditingController(
    text: _last['name'] as String? ?? _state.user?.name,
  );
  late final _phone = TextEditingController(
    text: _last['phone'] as String? ?? _state.user?.phone,
  );
  late final _licence = TextEditingController(
    text: _last['licence'] as String?,
  );
  final _destination = TextEditingController();
  final _note = TextEditingController();

  late String? _licencePhoto = _last['licencePhoto'] as String?;
  late String? _idProof = _last['idProof'] as String?;
  late DateTime _pickup = _days.first;
  String? _slot;
  int _units = 1;
  bool _outstation = false;
  bool _showOriginals = false;
  bool _validLicence = false;
  bool _terms = false;
  bool _showErrors = false;

  static final List<DateTime> _days = () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [for (var i = 0; i < 14; i++) today.add(Duration(days: i))];
  }();

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  Car get car => widget.car;
  bool get _monthly => car.rentPeriod == 'month';
  int get _maxUnits => _monthly ? 12 : 30;

  @override
  void dispose() {
    for (final c in [_name, _phone, _licence, _destination, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addLicencePhoto() async {
    final picked = await PhotoService.pickFromGallery(limit: 1);
    if (picked.isNotEmpty && mounted) {
      setState(() => _licencePhoto = picked.first);
    }
  }

  void _send() {
    setState(() => _showErrors = true);
    final formOk = _formKey.currentState!.validate();
    final chipsOk =
        _slot != null &&
        _idProof != null &&
        _showOriginals &&
        _validLicence &&
        _terms;
    if (!formOk || !chipsOk) {
      showSnack(context, tr('Please fill in the highlighted details'));
      return;
    }
    _state.requestRent(
      RentRequest(
        id: 'RR${DateTime.now().millisecondsSinceEpoch}',
        car: car,
        pickup: _pickup,
        slot: _slot!,
        units: _units,
        outstation: _outstation,
        destination: _outstation ? _destination.text.trim() : '',
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        licence: normalizeLicence(_licence.text),
        licencePhoto: _licencePhoto,
        idProof: _idProof!,
        note: _note.text.trim(),
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final rent = car.price * _units;
    final unitLabel = _monthly
        ? tr(_units == 1 ? '{n} month' : '{n} months', {'n': _units})
        : tr(_units == 1 ? '{n} day' : '{n} days', {'n': _units});
    final returnDate = _monthly
        ? DateTime(_pickup.year, _pickup.month + _units, _pickup.day)
        : _pickup.add(Duration(days: _units));

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('Request to rent'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 72,
                    height: 56,
                    child: CarImage(car: car),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        car.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        priceText(car),
                        style: TextStyle(
                          color: ZColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _Note(
              icon: Icons.verified_user_outlined,
              text: tr(
                'Takes about a minute. Owners reply faster to complete requests, and your licence number is shown masked in chat.',
              ),
            ),

            // ---------------- Trip
            _Heading(tr('Trip')),
            _Label(tr('Pickup date *')),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _days.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final d = _days[i];
                  final selected = d == _pickup;
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _pickup = d),
                    child: Container(
                      width: 56,
                      decoration: BoxDecoration(
                        color: selected ? ZColors.accent : ZColors.card,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected ? ZColors.accent : ZColors.border,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            i == 0 ? tr('Today') : tr(_weekdays[d.weekday - 1]),
                            style: TextStyle(
                              fontSize: 12,
                              color: selected
                                  ? ZColors.onAccent.withValues(alpha: 0.7)
                                  : ZColors.muted,
                            ),
                          ),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? ZColors.onAccent
                                  : ZColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            _Label(tr('Pickup time *')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in timeSlots)
                  ChoiceChip(
                    label: Text(s),
                    selected: _slot == s,
                    onSelected: (_) => setState(() => _slot = s),
                  ),
              ],
            ),
            if (_showErrors && _slot == null) _ErrorText(tr('Pick a time')),
            _Label(
              _monthly ? tr('How many months? *') : tr('How many days? *'),
            ),
            Row(
              children: [
                IconButton.outlined(
                  icon: const Icon(Icons.remove),
                  onPressed: _units > 1 ? () => setState(() => _units--) : null,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        unitLabel,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        tr('Return by {date}', {
                          'date': formatDate(returnDate),
                        }),
                        style: TextStyle(fontSize: 12, color: ZColors.muted),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  icon: const Icon(Icons.add),
                  onPressed: _units < _maxUnits
                      ? () => setState(() => _units++)
                      : null,
                ),
              ],
            ),
            _Label(tr('Where will you drive? *')),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(tr('Within the city')),
                  selected: !_outstation,
                  onSelected: (_) => setState(() => _outstation = false),
                ),
                ChoiceChip(
                  label: Text(tr('Outstation')),
                  selected: _outstation,
                  onSelected: (_) => setState(() => _outstation = true),
                ),
              ],
            ),
            if (_outstation) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _destination,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: tr('Destination *'),
                  hintText: tr('e.g. Pondicherry'),
                ),
                validator: (v) => (v ?? '').trim().length < 3
                    ? tr('This field is mandatory')
                    : null,
              ),
            ],

            // ---------------- Driver
            _Heading(tr('Driver details')),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: tr('Full name as on licence *'),
              ),
              validator: (v) => (v ?? '').trim().length < 3
                  ? tr('Enter your full name')
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: tr('Mobile number *'),
                prefixText: '+91  ',
                counterText: '',
              ),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? tr('This field is mandatory')
                  : validatePhone(v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _licence,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 \-]')),
                LengthLimitingTextInputFormatter(20),
              ],
              decoration: InputDecoration(
                labelText: tr('Driving licence number *'),
                hintText: 'TN01 20190012345',
              ),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? tr('This field is mandatory')
                  : isValidLicence(v!)
                  ? null
                  : tr('Enter a valid licence number, e.g. TN01 20190012345'),
            ),
            const SizedBox(height: 12),
            _LicencePhoto(
              path: _licencePhoto,
              onAdd: _addLicencePhoto,
              onRemove: () => setState(() => _licencePhoto = null),
            ),
            _Label(tr('ID proof you will show at pickup *')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in idProofTypes)
                  ChoiceChip(
                    label: Text(tr(id)),
                    selected: _idProof == id,
                    onSelected: (_) => setState(() => _idProof = id),
                  ),
              ],
            ),
            if (_showErrors && _idProof == null)
              _ErrorText(tr('Pick an ID proof')),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                tr('Only the type is asked now. Show the original at pickup.'),
                style: TextStyle(fontSize: 12, color: ZColors.muted),
              ),
            ),

            // ---------------- Agreement
            _Heading(tr('Before you send')),
            _Agree(
              value: _showOriginals,
              error: _showErrors && !_showOriginals,
              text: tr(
                'I will show my original driving licence and ID proof at pickup.',
              ),
              onChanged: (v) => setState(() => _showOriginals = v),
            ),
            _Agree(
              value: _validLicence,
              error: _showErrors && !_validLicence,
              text: tr(
                'I am 21 or older and my licence is valid for the whole trip.',
              ),
              onChanged: (v) => setState(() => _validLicence = v),
            ),
            _Agree(
              value: _terms,
              error: _showErrors && !_terms,
              text: car.deposit == null
                  ? tr(
                      'I will return it on time with the same fuel level, and pay for any damage, tolls or fines during my trip.',
                    )
                  : tr(
                      'I will pay the {deposit} refundable deposit at pickup, return it on time with the same fuel level, and pay for any damage, tolls or fines during my trip.',
                      {'deposit': formatPrice(car.deposit!)},
                    ),
              onChanged: (v) => setState(() => _terms = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('Note for the owner (optional)'),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ZColors.tealLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _SumRow('${priceText(car)} × $unitLabel', formatPrice(rent)),
                  if (car.deposit case final d?)
                    _SumRow(tr('Refundable deposit'), formatPrice(d)),
                  const Divider(height: 18),
                  _SumRow(
                    tr('Pay at pickup'),
                    formatPrice(rent + (car.deposit ?? 0)),
                    bold: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _send,
            child: Text(tr('Send rent request')),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 4),
    child: Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        color: Theme.of(context).colorScheme.error,
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: ZColors.tealLight,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: tintOr(icon, ZColors.primary)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    ),
  );
}

class _Agree extends StatelessWidget {
  const _Agree({
    required this.value,
    required this.error,
    required this.text,
    required this.onChanged,
  });

  final bool value;
  final bool error;
  final String text;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
    value: value,
    onChanged: (v) => onChanged(v ?? false),
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: EdgeInsets.zero,
    dense: true,
    isError: error,
    title: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        color: error ? Theme.of(context).colorScheme.error : null,
      ),
    ),
  );
}

class _LicencePhoto extends StatelessWidget {
  const _LicencePhoto({
    required this.path,
    required this.onAdd,
    required this.onRemove,
  });

  final String? path;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = path;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ZColors.card,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: ZColors.cardBorder),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              width: 64,
              height: 44,
              child: p == null
                  ? ColoredBox(
                      color: ZColors.bg,
                      child: Icon(
                        Icons.badge_outlined,
                        color: tintOr(Icons.badge_outlined, ZColors.muted),
                      ),
                    )
                  : Image(image: PhotoService.provider(p), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p == null
                      ? tr('Licence photo (recommended)')
                      : tr('Licence photo added'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  tr('Owners confirm faster when they can see it.'),
                  style: TextStyle(fontSize: 12, color: ZColors.muted),
                ),
              ],
            ),
          ),
          p == null
              ? TextButton(onPressed: onAdd, child: Text(tr('Add')))
              : TextButton(onPressed: onRemove, child: Text(tr('Remove'))),
        ],
      ),
    );
  }
}

class _SumRow extends StatelessWidget {
  const _SumRow(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

/// The renter's requests, upcoming first.
class RentRequestsScreen extends StatelessWidget {
  const RentRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final upcoming = state.rentRequests.where((r) => r.isUpcoming).toList()
      ..sort((a, b) => a.pickup.compareTo(b.pickup));
    final past = state.rentRequests.where((r) => !r.isUpcoming).toList();

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('My rent requests'))),
      body: state.rentRequests.isEmpty
          ? EmptyState(
              icon: Icons.car_rental_outlined,
              title: tr('No rent requests yet'),
              message: tr(
                'Open a car or bike for rent and tap "Request to rent".',
              ),
              actionLabel: tr('Browse cars'),
              onAction: () {
                state.setTab(0);
                Navigator.pop(context);
              },
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (upcoming.isNotEmpty) ...[
                  SectionHeader(title: tr('Upcoming')),
                  for (final r in upcoming) _RequestCard(request: r),
                ],
                if (past.isNotEmpty) ...[
                  SectionHeader(title: tr('Past & cancelled')),
                  for (final r in past) _RequestCard(request: r),
                ],
              ],
            ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});

  final RentRequest request;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final r = request;
    final cancelled = r.status == BookingStatus.cancelled;
    final (String label, Color color) = cancelled
        ? ('CANCELLED', Colors.red)
        : r.isUpcoming
        ? ('REQUESTED', ZColors.blue)
        : ('COMPLETED', ZColors.muted);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZColors.card,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: ZColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: 72,
                  height: 56,
                  child: CarImage(car: r.car),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.car.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDate(r.pickup)} → ${formatDate(r.returnDate)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${r.slot} • ${formatPrice(r.rentTotal)}',
                      style: TextStyle(fontSize: 12, color: ZColors.muted),
                    ),
                  ],
                ),
              ),
              Text(
                tr(label),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          if (r.isUpcoming) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                    ),
                    onPressed: () async {
                      final ok = await confirm(
                        context,
                        title: tr('Cancel rent request?'),
                        message: tr(
                          'The seller will see a cancellation message in your chat.',
                        ),
                        action: tr('Cancel request'),
                      );
                      if (ok) state.cancelRentRequest(r);
                    },
                    child: Text(tr('Cancel')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                    ),
                    onPressed: () {
                      final conv = state.openChat(r.car);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatDetailScreen(conversation: conv),
                        ),
                      );
                    },
                    child: Text(tr('Open chat')),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
