import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/owner/reminder_text.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openRentReminder(
  BuildContext context, {
  required String phone,
  required String message,
}) async {
  final uri = Uri.parse(
    'https://wa.me/91$phone?text=${Uri.encodeComponent(message)}',
  );
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (opened || !context.mounted) {
    return;
  }
  await Clipboard.setData(ClipboardData(text: message));
  if (!context.mounted) {
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('WhatsApp did not open. The message is copied.'),
    ),
  );
}

Future<void> showReminderSheet(BuildContext context, String tenantId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => ReminderSheet(tenantId: tenantId),
  );
}

class ReminderSheet extends ConsumerStatefulWidget {
  const ReminderSheet({super.key, required this.tenantId});

  final String tenantId;

  @override
  ConsumerState<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<ReminderSheet> {
  ReminderLanguage _language = ReminderLanguage.english;

  @override
  Widget build(BuildContext context) {
    final row = ref
        .watch(rentRowsProvider)
        .where((item) => item.tenant.id == widget.tenantId)
        .firstOrNull;
    if (row == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('This tenant is no longer on the rent list.'),
      );
    }
    final month = ref.watch(rentLedgerProvider).month;
    final message = rentReminder(
      language: _language,
      name: row.tenant.name,
      rent: row.tenant.rent,
      ebShare: row.tenant.ebShare,
      dueDate: DateTime(month.year, month.month, 25),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text(
              'Send reminder',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              row.tenant.name,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            SegmentedButton<ReminderLanguage>(
              segments: const [
                ButtonSegment(
                  value: ReminderLanguage.english,
                  label: Text('English'),
                ),
                ButtonSegment(
                  value: ReminderLanguage.tamil,
                  label: Text('Tamil'),
                ),
              ],
              selected: {_language},
              onSelectionChanged: (value) {
                setState(() => _language = value.first);
              },
            ),
            const SizedBox(height: 16),
            _MessagePreview(message: message),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Send',
              onPressed: () => openRentReminder(
                context,
                phone: row.tenant.phone,
                message: message,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showSendAllSheet(BuildContext context, List<String> tenantIds) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SendAllSheet(tenantIds: tenantIds),
  );
}

class SendAllSheet extends ConsumerStatefulWidget {
  const SendAllSheet({super.key, required this.tenantIds});

  final List<String> tenantIds;

  @override
  ConsumerState<SendAllSheet> createState() => _SendAllSheetState();
}

class _SendAllSheetState extends ConsumerState<SendAllSheet> {
  ReminderLanguage _language = ReminderLanguage.english;
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final ids = widget.tenantIds;
    if (ids.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('No pending tenants.'),
      );
    }
    final tenantId = ids[_index.clamp(0, ids.length - 1)];
    final row = ref
        .watch(rentRowsProvider)
        .where((item) => item.tenant.id == tenantId)
        .firstOrNull;
    final month = ref.watch(rentLedgerProvider).month;
    final message = row == null
        ? ''
        : rentReminder(
            language: _language,
            name: row.tenant.name,
            rent: row.tenant.rent,
            ebShare: row.tenant.ebShare,
            dueDate: DateTime(month.year, month.month, 25),
          );
    final last = _index >= ids.length - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pending ${_index + 1} of ${ids.length}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            row?.tenant.name ?? 'Tenant left',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<ReminderLanguage>(
            segments: const [
              ButtonSegment(
                value: ReminderLanguage.english,
                label: Text('English'),
              ),
              ButtonSegment(
                value: ReminderLanguage.tamil,
                label: Text('Tamil'),
              ),
            ],
            selected: {_language},
            onSelectionChanged: (value) =>
                setState(() => _language = value.first),
          ),
          const SizedBox(height: 16),
          if (message.isNotEmpty) _MessagePreview(message: message),
          const SizedBox(height: 16),
          if (row != null)
            PrimaryButton(
              label: 'Send',
              onPressed: () => openRentReminder(
                context,
                phone: row.tenant.phone,
                message: message,
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              if (last) {
                Navigator.of(context).pop();
                return;
              }
              setState(() => _index += 1);
            },
            child: Text(last ? 'Done' : 'Next tenant'),
          ),
        ],
      ),
    );
  }
}

class _MessagePreview extends StatelessWidget {
  const _MessagePreview({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7F6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
