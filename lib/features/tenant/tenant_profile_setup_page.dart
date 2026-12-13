import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/tenant/tenant_experience.dart';
import 'package:pgpulse/features/tenant/tenant_profile_photo.dart';

const _facilities = [
  'Wi-Fi',
  'Food',
  'AC',
  'Laundry',
  'Attached Bathroom',
  'Housekeeping',
  'Parking',
  'CCTV / Security',
];

const _accommodationOptions = [
  "Men's PG",
  "Women's PG",
  'Co-living',
  'No preference',
];
const _occupationOptions = [
  'Student',
  'Working Professional',
  'Other',
  'Prefer not to say',
];
const _sharingOptions = [
  'Single',
  'Two sharing',
  'Three sharing',
  'Four sharing',
  'No preference',
];
const _foodOptions = ['Veg', 'Non-veg', 'Both', 'No preference'];

class TenantProfileSetupPage extends ConsumerStatefulWidget {
  const TenantProfileSetupPage({
    super.key,
    this.firstRun = false,
    this.onSaved,
  });

  final bool firstRun;
  final VoidCallback? onSaved;

  @override
  ConsumerState<TenantProfileSetupPage> createState() =>
      _TenantProfileSetupPageState();
}

class _TenantProfileSetupPageState
    extends ConsumerState<TenantProfileSetupPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _cityController;
  late final TextEditingController _areaController;
  late final TextEditingController _workplaceController;
  late final TextEditingController _budgetController;
  final _imagePicker = ImagePicker();

  String? _gender;
  String _accommodation = 'No preference';
  String _occupation = 'Prefer not to say';
  String _sharing = 'No preference';
  String _food = 'No preference';
  DateTime? _moveInDate;
  String? _photoPath;
  Set<String> _selectedFacilities = {};
  bool _saving = false;
  bool _pickingPhoto = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider);
    final profile = ref.read(tenantExperienceProvider).profile;
    final account = ref
        .read(demoAccountsProvider)
        .where((item) => item.phone == user?.phone)
        .firstOrNull;

    _nameController = TextEditingController(
      text: profile?.fullName ?? user?.name ?? '',
    );
    _emailController = TextEditingController(
      text: profile?.email ?? account?.email ?? '',
    );
    _cityController = TextEditingController(text: profile?.preferredCity ?? '');
    _areaController = TextEditingController(text: profile?.preferredArea ?? '');
    _workplaceController = TextEditingController(
      text: profile?.workplaceLocation ?? '',
    );
    _budgetController = TextEditingController(
      text: profile?.monthlyBudget?.toString() ?? '',
    );
    _gender = profile?.gender;
    _accommodation = profile?.accommodation ?? _accommodation;
    _occupation = profile?.occupation ?? _occupation;
    _sharing = profile?.roomSharing ?? _sharing;
    _food = profile?.foodPreference ?? _food;
    _moveInDate = profile?.moveInDate;
    _photoPath = profile?.photoPath;
    _selectedFacilities = {...?profile?.facilities};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _areaController.dispose();
    _workplaceController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _selectPhoto() async {
    if (_pickingPhoto) return;
    setState(() {
      _pickingPhoto = true;
      _error = null;
    });

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 86,
      );
      if (image == null || !mounted) return;

      final user = ref.read(authProvider);
      if (user == null || user.role != UserRole.tenant) {
        throw StateError('A signed-in tenant is required to add a photo.');
      }
      final savedPath = await saveTenantProfilePhoto(image, user.phone);
      if (savedPath == null) {
        if (mounted) {
          setState(
            () => _error =
                'Profile photos can only be saved from the Android or iOS app.',
          );
        }
        return;
      }
      if (mounted) setState(() => _photoPath = savedPath);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _error =
              error.message ?? 'Could not open your photo library. Try again.',
        );
      }
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not save that photo: $error');
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _pickMoveInDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveInDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: 'Preferred move-in date',
    );
    if (picked != null) setState(() => _moveInDate = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate() || _saving) return;
    final user = ref.read(authProvider);
    if (user == null || user.role != UserRole.tenant) {
      setState(() => _error = 'Please sign in as a PG User / Tenant.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final budget = int.tryParse(_budgetController.text.trim());
    final profile = TenantProfile(
      fullName: _nameController.text.trim(),
      email: _emptyToNull(_emailController.text),
      gender: _gender,
      preferredCity: _cityController.text.trim(),
      preferredArea: _emptyToNull(_areaController.text),
      workplaceLocation: _emptyToNull(_workplaceController.text),
      moveInDate: _moveInDate,
      accommodation: _accommodation,
      occupation: _occupation,
      monthlyBudget: budget,
      roomSharing: _sharing,
      foodPreference: _food,
      facilities: _selectedFacilities,
      photoPath: _photoPath,
    );

    try {
      await ref.read(tenantExperienceProvider.notifier).saveProfile(profile);
      if (!mounted) return;
      if (widget.onSaved != null) {
        widget.onSaved!();
      } else {
        Navigator.of(context).pop();
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not save your profile: $error');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: widget.firstRun ? null : const BackButton(),
        title: const Text('Profile setup'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: CustomScrollView(
            key: const ValueKey('tenant-profile-scroll'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                sliver: SliverList.list(
                  children: [
                    const TenantFlowProgress(currentStep: 1),
                    const SizedBox(height: 24),
                    Text(
                      "Let's set up your profile",
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tell us a little about yourself to help us find the right stay for you.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionCard(
                      title: 'Personal details',
                      icon: Icons.person_outline_rounded,
                      children: [
                        Center(
                          child: Column(
                            children: [
                              Semantics(
                                label: 'Optional profile photo',
                                child: CircleAvatar(
                                  radius: 42,
                                  backgroundColor: AppColors.background,
                                  backgroundImage:
                                      tenantProfilePhotoImage(_photoPath),
                                  child:
                                      tenantProfilePhotoImage(_photoPath) ==
                                          null
                                      ? const Icon(
                                          Icons.person_outline_rounded,
                                          size: 40,
                                          color: AppColors.primary,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _pickingPhoto ? null : _selectPhoto,
                                icon: _pickingPhoto
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.add_a_photo_outlined),
                                label: Text(
                                  _photoPath == null
                                      ? 'Add photo (optional)'
                                      : 'Change photo',
                                ),
                              ),
                            ],
                          ),
                        ),
                        _fieldLabel('Full name *'),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          decoration: const InputDecoration(
                            hintText: 'Your full name',
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().length < 2) {
                              return 'Enter your full name.';
                            }
                            return null;
                          },
                        ),
                        _fieldLabel('Mobile number'),
                        TextFormField(
                          initialValue: user?.phone ?? '',
                          readOnly: true,
                          decoration: InputDecoration(
                            prefixText: '+91 ',
                            suffixIcon: const Icon(
                              Icons.phone_android_outlined,
                              color: AppColors.textMuted,
                            ),
                            helperText:
                                'Live SMS verification is unavailable in this offline demo.',
                          ),
                        ),
                        _fieldLabel('Email address (optional)'),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            hintText: 'you@example.com',
                          ),
                          validator: (value) {
                            final email = (value ?? '').trim();
                            if (email.isNotEmpty &&
                                !RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                ).hasMatch(email)) {
                              return 'Enter a valid email address.';
                            }
                            return null;
                          },
                        ),
                        _fieldLabel('Gender (optional)'),
                        DropdownButtonFormField<String>(
                          value: _gender ?? '',
                          decoration: const InputDecoration(
                            hintText: 'Choose if you want to',
                          ),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('Not specified')),
                            DropdownMenuItem(value: 'Woman', child: Text('Woman')),
                            DropdownMenuItem(value: 'Man', child: Text('Man')),
                            DropdownMenuItem(
                              value: 'Non-binary',
                              child: Text('Non-binary'),
                            ),
                            DropdownMenuItem(
                              value: 'Prefer not to say',
                              child: Text('Prefer not to say'),
                            ),
                          ],
                          onChanged: (value) => setState(
                            () => _gender = value == null || value.isEmpty
                                ? null
                                : value,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'Location preferences',
                      icon: Icons.location_on_outlined,
                      children: [
                        _fieldLabel('Preferred city *'),
                        TextFormField(
                          key: const ValueKey('tenant-preferred-city'),
                          controller: _cityController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'e.g. Chennai',
                            prefixIcon: Icon(Icons.location_city_outlined),
                          ),
                          validator: (value) =>
                              (value ?? '').trim().isEmpty
                                  ? 'Enter your preferred city.'
                                  : null,
                        ),
                        _fieldLabel('Preferred area (optional)'),
                        TextFormField(
                          controller: _areaController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Neighbourhood or locality',
                          ),
                        ),
                        _fieldLabel('College / workplace location (optional)'),
                        TextFormField(
                          controller: _workplaceController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'College, office or landmark',
                          ),
                        ),
                        _fieldLabel('Preferred move-in date (optional)'),
                        OutlinedButton.icon(
                          onPressed: _pickMoveInDate,
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(
                            _moveInDate == null
                                ? 'Choose a date'
                                : DateFormat.yMMMd().format(_moveInDate!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'Accommodation preferences',
                      icon: Icons.apartment_rounded,
                      children: [
                        _fieldLabel('Looking for'),
                        _optionsDropdown(
                          value: _accommodation,
                          options: _accommodationOptions,
                          onChanged: (value) =>
                              setState(() => _accommodation = value),
                        ),
                        _fieldLabel('Occupation'),
                        _optionsDropdown(
                          value: _occupation,
                          options: _occupationOptions,
                          onChanged: (value) =>
                              setState(() => _occupation = value),
                        ),
                        _fieldLabel('Monthly budget (optional)'),
                        TextFormField(
                          controller: _budgetController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Maximum monthly rent',
                            prefixText: '₹ ',
                          ),
                          validator: (value) {
                            final amount = (value ?? '').trim();
                            if (amount.isNotEmpty &&
                                (int.tryParse(amount) == null ||
                                    int.parse(amount) <= 0)) {
                              return 'Enter a budget greater than zero.';
                            }
                            return null;
                          },
                        ),
                        _fieldLabel('Room sharing'),
                        _optionsDropdown(
                          value: _sharing,
                          options: _sharingOptions,
                          onChanged: (value) =>
                              setState(() => _sharing = value),
                        ),
                        _fieldLabel('Food preference'),
                        _optionsDropdown(
                          value: _food,
                          options: _foodOptions,
                          onChanged: (value) => setState(() => _food = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'Facilities you prefer',
                      icon: Icons.wifi_rounded,
                      children: [
                        Text(
                          'Choose any that matter to you.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final facility in _facilities)
                              FilterChip(
                                label: Text(facility),
                                selected: _selectedFacilities.contains(
                                  facility,
                                ),
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedFacilities = {
                                        ..._selectedFacilities,
                                        facility,
                                      };
                                    } else {
                                      _selectedFacilities = {
                                        ..._selectedFacilities,
                                      }..remove(facility);
                                    }
                                  });
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.vacant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Your profile is saved on this device only. This offline demo does not sync across devices.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(widget.firstRun ? 'Continue' : 'Save profile'),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _optionsDropdown({
    required String value,
    required List<String> options,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      items: [
        for (final option in options)
          DropdownMenuItem(value: option, child: Text(option)),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class TenantFlowProgress extends StatelessWidget {
  const TenantFlowProgress({super.key, required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $currentStep of 4',
      child: Row(
        children: [
          for (var index = 1; index <= 4; index++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                decoration: BoxDecoration(
                  color: index <= currentStep
                      ? AppColors.primary
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            if (index < 4) const SizedBox(width: 7),
          ],
        ],
      ),
    );
  }
}
