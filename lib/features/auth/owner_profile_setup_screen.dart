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
  const OwnerProfileSetupScreen({super.key, this.draft});

  final DemoAccountDraft? draft;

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
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  final _picker = ImagePicker();
  final _photoPaths = <String>[];
  final _documentPaths = <String>[];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider);
    final application = ref
        .read(ownerApplicationsProvider)
        .where((item) => item.ownerId == user?.phone)
        .firstOrNull;
    _nameController = TextEditingController(
      text: widget.draft?.name ?? application?.ownerName ?? user?.name ?? '',
    );
    _businessController = TextEditingController(
      text: application?.businessName ?? '',
    );
    _addressController = TextEditingController(
      text: application?.address ?? '',
    );
    _buildingCountController = TextEditingController(
      text: application?.buildingCount.toString() ?? '1',
    );
    _verificationController = TextEditingController(
      text: application?.verificationDetails ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.draft?.phone ?? application?.mobile ?? user?.phone ?? '',
    );
    _emailController = TextEditingController(
      text: widget.draft?.email ?? application?.email ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _businessController.dispose();
    _addressController.dispose();
    _buildingCountController.dispose();
    _verificationController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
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
      final draft = widget.draft;
      if (draft == null) {
        final user = ref.read(authProvider);
        if (user == null || user.role != UserRole.owner) {
          throw StateError('A trusted approved Owner account is required.');
        }
        final saved = await ref.read(sharedPreferencesProvider).setBool(
          SessionKeys.ownerProfileComplete(user.phone),
          true,
        );
        if (!saved) {
          throw StateError('Could not save the Owner profile.');
        }
        ref.invalidate(approvedOwnerProfileCompleteProvider);
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        return;
      }
      final applicationDraft = draft;
      final now = DateTime.now();
      final submitted = ref
          .read(ownerApplicationsProvider.notifier)
          .submit(
            OwnerApplication(
              id: 'owner_application_${now.microsecondsSinceEpoch}',
              ownerId: applicationDraft.phone,
              ownerName: name,
              mobile: applicationDraft.phone,
              email: applicationDraft.email,
              businessName: businessName,
              address: address,
              buildingCount: buildingCount,
              verificationDetails: verification,
              photoPaths: _photoPaths,
              documentPaths: _documentPaths,
              passwordSalt: applicationDraft.passwordSalt,
              passwordHash: applicationDraft.passwordHash,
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
            AppUser(
              name: name,
              phone: applicationDraft.phone,
              role: UserRole.owner,
            ),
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
            readOnly: widget.draft == null,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneController,
            readOnly: true,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Verified mobile number',
              prefixIcon: Icon(Icons.phone_android_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            readOnly: true,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Verified email address',
              prefixIcon: Icon(Icons.email_outlined),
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
