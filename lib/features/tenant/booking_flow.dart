import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/theme/app_theme.dart';
import 'package:pgpulse/core/utils/formatters.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/data/models/booking.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/pg.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/booking_quote.dart';
import 'package:pgpulse/features/tenant/tenant_tab.dart';

class BookingFlowPage extends ConsumerStatefulWidget {
  const BookingFlowPage({super.key, required this.pg, required this.opening});

  final Pg pg;
  final BedOpening opening;

  @override
  ConsumerState<BookingFlowPage> createState() => _BookingFlowPageState();
}

enum _BookingStep { dates, pay, success }

class _BookingFlowPageState extends ConsumerState<BookingFlowPage> {
  late DateTime _checkIn;
  late DateTime _checkOut;
  _BookingStep _step = _BookingStep.dates;
  String _upiApp = 'GPay';
  bool _paying = false;
  String? _bookingId;

  static const _apps = <(String, Color)>[
    ('GPay', Color(0xFF1A73E8)),
    ('PhonePe', Color(0xFF5F259F)),
    ('Paytm', Color(0xFF00BAF2)),
  ];

  @override
  void initState() {
    super.initState();
    final today = dateOnly(DateTime.now());
    _checkIn = earliestCheckIn(widget.opening, today);
    _checkOut = checkoutFor(_checkIn, 30);
  }

  StayQuote get _quote {
    return stayQuote(
      monthlyRent: widget.pg.priceFrom,
      checkIn: _checkIn,
      checkOut: _checkOut,
    )!;
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    return PopScope(
      canPop: _step != _BookingStep.success && !_paying,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_title),
          automaticallyImplyLeading: _step != _BookingStep.success,
        ),
        body: switch (_step) {
          _BookingStep.dates => _DatesStep(
            pg: widget.pg,
            opening: widget.opening,
            quote: quote,
            onPickRange: _pickRange,
            onDays: _setDays,
          ),
          _BookingStep.pay => _PayStep(
            quote: quote,
            apps: _apps,
            selected: _upiApp,
            onSelected: (app) => setState(() => _upiApp = app),
          ),
          _BookingStep.success => _SuccessStep(
            pgName: widget.pg.name,
            bookingId: _bookingId ?? '',
            quote: quote,
            bedCode: widget.opening.code,
          ),
        },
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: switch (_step) {
              _BookingStep.dates => PrimaryButton(
                label: 'Continue to pay',
                onPressed: () => setState(() => _step = _BookingStep.pay),
              ),
              _BookingStep.pay => PrimaryButton(
                label: 'Pay ${formatInr(quote.total)}',
                busy: _paying,
                onPressed: _pay,
              ),
              _BookingStep.success => PrimaryButton(
                label: 'Go to My Stay',
                onPressed: _goToStay,
              ),
            },
          ),
        ),
      ),
    );
  }

  String get _title => switch (_step) {
    _BookingStep.dates => 'Book bed',
    _BookingStep.pay => 'Pay with UPI',
    _BookingStep.success => 'Booking confirmed',
  };

  Future<void> _pickRange() async {
    final quote = _quote;
    final first = earliestCheckIn(widget.opening, DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: first.add(const Duration(days: 180)),
      initialDateRange: DateTimeRange(
        start: quote.checkIn,
        end: quote.checkOut,
      ),
      helpText: '20-day or 30-day stay',
      saveText: 'Done',
    );
    if (picked == null || !mounted) {
      return;
    }
    final next = stayQuote(
      monthlyRent: widget.pg.priceFrom,
      checkIn: picked.start,
      checkOut: picked.end,
    );
    if (next == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a 20-day or 30-day stay.')),
      );
      return;
    }
    setState(() {
      _checkIn = next.checkIn;
      _checkOut = next.checkOut;
    });
  }

  void _setDays(int days) {
    setState(() => _checkOut = checkoutFor(_checkIn, days));
  }

  Future<void> _pay() async {
    final user = ref.read(authProvider);
    if (user == null || _paying) {
      return;
    }
    setState(() => _paying = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) {
      return;
    }
    final quote = _quote;
    final id = newBookingId(DateTime.now());
    ref
        .read(bookingsProvider.notifier)
        .request(
          Booking(
            id: id,
            pgId: widget.pg.id,
            pgName: widget.pg.name,
            guestName: user.name,
            phone: user.phone,
            sharing: widget.opening.sharing,
            ac: widget.pg.ac,
            status: BookingStatus.confirmed,
            moveIn: quote.checkIn,
            checkOut: quote.checkOut,
            bedCode: widget.opening.code,
            rent: quote.rent,
            deposit: quote.deposit,
            platformFee: quote.platformFee,
            upiApp: _upiApp,
          ),
        );
    setState(() {
      _paying = false;
      _bookingId = id;
      _step = _BookingStep.success;
    });
  }

  void _goToStay() {
    ref.read(tenantTabProvider.notifier).select(2);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

class _DatesStep extends StatelessWidget {
  const _DatesStep({
    required this.pg,
    required this.opening,
    required this.quote,
    required this.onPickRange,
    required this.onDays,
  });

  final Pg pg;
  final BedOpening opening;
  final StayQuote quote;
  final VoidCallback onPickRange;
  final ValueChanged<int> onDays;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(pg.name, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Bed ${opening.code} · ${opening.sharing.cardLabel}',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPickRange,
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Check-in and check-out',
            ),
            child: Text(
              '${formatDate(quote.checkIn)} – ${formatDate(quote.checkOut)}',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final days in const [20, 30])
              ChoiceChip(
                label: Text('$days days'),
                selected: quote.days == days,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: quote.days == days ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => onDays(days),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Price summary', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _PriceCard(quote: quote),
      ],
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.quote});

  final StayQuote quote;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card,
      child: Column(
        children: [
          _PriceRow(
            label: 'Rent · ${quote.days} days',
            value: formatInr(quote.rent),
          ),
          const SizedBox(height: 8),
          _PriceRow(label: 'Deposit', value: formatInr(quote.deposit)),
          const SizedBox(height: 8),
          _PriceRow(label: 'Platform fee', value: formatInr(quote.platformFee)),
          const Divider(height: 24),
          _PriceRow(
            label: 'Total',
            value: formatInr(quote.total),
            strong: true,
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: AppColors.primary)
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}

class _PayStep extends StatelessWidget {
  const _PayStep({
    required this.quote,
    required this.apps,
    required this.selected,
    required this.onSelected,
  });

  final StayQuote quote;
  final List<(String, Color)> apps;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          formatInr(quote.total),
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: 4),
        Text(
          'Mock UPI payment. No money moves.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        for (final app in apps) ...[
          _UpiTile(
            name: app.$1,
            color: app.$2,
            selected: selected == app.$1,
            onTap: () => onSelected(app.$1),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _UpiTile extends StatelessWidget {
  const _UpiTile({
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color,
                child: Text(
                  name.characters.first,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessStep extends StatelessWidget {
  const _SuccessStep({
    required this.pgName,
    required this.bookingId,
    required this.quote,
    required this.bedCode,
  });

  final String pgName;
  final String bookingId;
  final StayQuote quote;
  final String bedCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      children: [
        Center(
          child:
              Container(
                    width: 112,
                    height: 112,
                    decoration: const BoxDecoration(
                      color: AppColors.paid,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 72,
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 280.ms)
                  .scale(
                    begin: const Offset(0.6, 0.6),
                    end: const Offset(1, 1),
                    duration: 420.ms,
                    curve: Curves.easeOutBack,
                  ),
        ),
        const SizedBox(height: 24),
        Text(
          'Bed booked',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Demo booking confirmed. No payment was processed.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Text(
          pgName,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Bed $bedCode · ${formatDate(quote.checkIn)} – ${formatDate(quote.checkOut)}',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        Text(
          bookingId,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: AppColors.primary),
        ),
      ],
    );
  }
}
