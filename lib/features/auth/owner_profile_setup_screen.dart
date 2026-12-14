import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/owner_application.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/auth_scaffold.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';

class OwnerProfileSetupScreen extends ConsumerStatefulWidget {
  const OwnerProfileSetupScreen({super.key, required this.draft});

  final DemoAccountDraft draft;

  @override
  ConsumerState<OwnerProfileSetupScreen> createState() =>
      _OwnerProfileSetupScreenState();
}

class _OwnerProfileSetupScreenState
    extends ConsumerState<OwnerProfileSetupScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _businessController;
  late final TextEditingController _addressController;
  late final TextEditingController _buildingCountController;
  late final TextEditingController _verificationController;
  final _picker = ImagePicker();
  final _photoPaths = <String>[];
  final _documentPaths = <String>[];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.draft.name);
    _businessController = TextEditingController();
    _addressController = TextEditingController();
    _buildingCountController = TextEditingController(text: '1');
    _verificationController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _businessController.dispose();
    _addressController.dispose();
    _buildingCountController.dispose();
    _verificationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final businessName = _businessController.text.trim();
    final address = _addressController.text.trim();
    final buildingCount = int.tryParse(_buildingCountController.text.trim());
    final verification = _verificationController.text.trim();
    if (name.length < 2 ||
        businessName.length < 3 ||
        address.length < 8 ||
        buildingCount == null ||
        buildingCount < 1 ||
        verification.length < 5) {
      setState(
        () => _error =
            'Complete your name, PG business, address, buildings and verification details.',
      );
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = DemoAccountDraft(
        name: name,
        email: widget.draft.email,
        phone: widget.draft.phone,
        passwordSalt: widget.draft.passwordSalt,
        passwordHash: widget.draft.passwordHash,
      );
      final now = DateTime.now();
      final submitted = ref
          .read(ownerApplicationsProvider.notifier)
          .submit(
            OwnerApplication(
              id: 'owner_application_${now.microsecondsSinceEpoch}',
              ownerId: draft.phone,
              ownerName: name,
              mobile: draft.phone,
              email: draft.email,
              businessName: businessName,
              address: address,
              buildingCount: buildingCount,
              verificationDetails: verification,
              photoPaths: _photoPaths,
              documentPaths: _documentPaths,
              passwordSalt: draft.passwordSalt,
              passwordHash: draft.passwordHash,
              status: OwnerApplicationStatus.pending,
              submittedAt: now,
              history: [
                OwnerApplicationHistory(
                  status: OwnerApplicationStatus.pending,
                  at: now,
                ),
              ],
            ),
          );
      if (!submitted) {
        throw StateError('An owner application already exists.');
      }
      await ref
          .read(authProvider.notifier)
          .loginApplicationStatus(
            AppUser(name: name, phone: draft.phone, role: UserRole.owner),
          );
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhotos() async {
    final files = await _picker.pickMultiImage();
    if (!mounted) return;
    setState(() => _photoPaths.addAll(files.map((file) => file.path)));
  }

  Future<void> _pickDocument() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file != null && mounted) {
      setState(() => _documentPaths.add(file.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Set up your owner profile',
      subtitle: 'Submit your PG business details for Super Admin approval.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('owner-profile-name'),
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('owner-business-name'),
            controller: _businessController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'PG business name',
              prefixIcon: Icon(Icons.business_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('owner-address'),
            controller: _addressController,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'PG address',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('owner-building-count'),
            controller: _buildingCountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Number of PG buildings',
              prefixIcon: Icon(Icons.apartment_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('owner-verification-details'),
            controller: _verificationController,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Verification details',
              hintText: 'Business registration or property ownership details',
              prefixIcon: Icon(Icons.verified_user_outlined),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickPhotos,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(
              _photoPaths.isEmpty
                  ? 'Add PG photos'
                  : '${_photoPaths.length} PG photo(s) added',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickDocument,
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(
              _documentPaths.isEmpty
                  ? 'Add verification document'
                  : '${_documentPaths.length} document(s) added',
            ),
          ),
          TextField(
            enabled: false,
            decoration: InputDecoration(
              labelText: 'Email',
              prefixIcon: const Icon(Icons.email_outlined),
              hintText: widget.draft.email,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            enabled: false,
            decoration: InputDecoration(
              labelText: 'Phone Number',
              prefixIcon: const Icon(Icons.phone_outlined),
              hintText: widget.draft.phone,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.vacant),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Submit application'),
          ),
        ],
      ),
    );
  }
}
