import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/auth_flow.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:pgpulse/screens/profile/legal_document_screen.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _login = false;
  bool _passwordVisible = false;
  bool _busy = false;
  String? _error;
  late Country _selectedCountry;

  @override
  void initState() {
    super.initState();
    _selectedCountry = countries.firstWhere((country) => country.code == 'IN');
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    if (_login && (email.isNotEmpty || password.isNotEmpty)) {
      if (email.isEmpty) {
        setState(() => _error = 'Enter your email address.');
        return;
      }
      if (password.isEmpty) {
        setState(() => _error = 'Enter your password.');
        return;
      }
      setState(() {
        _error = null;
        _busy = true;
      });
      try {
        final loggedIn = await ref
            .read(authProvider.notifier)
            .loginWithCredentials(email: email, password: password);
        if (mounted && !loggedIn) {
          setState(() => _error = 'Email or password is incorrect.');
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    if (!RegExp(r'^\d+$').hasMatch(phone)) {
      setState(
        () =>
            _error = 'Enter a valid phone number for ${_selectedCountry.name}.',
      );
      return;
    }

    final e164 = '+${_selectedCountry.fullCountryCode}$phone';
    final isoCode = IsoCode.values.where(
      (code) => code.name == _selectedCountry.code,
    );
    if (isoCode.isEmpty) {
      setState(() => _error = 'Select a valid country code.');
      return;
    }
    try {
      final parsed = PhoneNumber.parse(e164, destinationCountry: isoCode.first);
      if (!parsed.isValid()) {
        setState(
          () => _error =
              'Enter a valid phone number for ${_selectedCountry.name}.',
        );
        return;
      }
    } catch (_) {
      setState(
        () =>
            _error = 'Enter a valid phone number for ${_selectedCountry.name}.',
      );
      return;
    }

    if (!_login) {
      final name = _nameController.text.trim();
      if (name.length < 2) {
        setState(() => _error = 'Enter your full name.');
        return;
      }
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        setState(() => _error = 'Enter a valid email address.');
        return;
      }
      if (password.length < 8) {
        setState(() => _error = 'Password must be at least 8 characters.');
        return;
      }
      final exists = ref
          .read(demoAccountsProvider)
          .any(
            (account) =>
                account.phone == e164 || account.email?.toLowerCase() == email,
          );
      if (exists) {
        setState(() => _error = 'An account already uses that phone or email.');
        return;
      }

      setState(() {
        _error = null;
        _busy = true;
      });
      late final DemoAccountDraft draft;
      try {
        draft = await DemoAccountDraft.create(
          name: name,
          email: email,
          phone: e164,
          password: password,
        );
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      if (!mounted) return;
      await Navigator.of(context).pushNamed(AuthRoutes.otp, arguments: draft);
      return;
    }

    setState(() => _error = null);
    await Navigator.of(context).pushNamed(AuthRoutes.otp, arguments: phone);
  }

  void _showOfflineMessage(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature is unavailable in this offline demo.')),
    );
  }

  Future<void> _openCountryPicker() async {
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    final Country? selected;
    if (isWide) {
      selected = await showDialog<Country>(
        context: context,
        builder: (dialogContext) => Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 48,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440, maxHeight: 620),
            child: _CountryPickerContent(
              selectedCountry: _selectedCountry,
              onSelected: (country) => Navigator.of(dialogContext).pop(country),
            ),
          ),
        ),
      );
    } else {
      selected = await showModalBottomSheet<Country>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.72,
            child: _CountryPickerContent(
              selectedCountry: _selectedCountry,
              onSelected: (country) => Navigator.of(sheetContext).pop(country),
            ),
          ),
        ),
      );
    }
    if (!mounted) return;
    if (selected != null) {
      final chosen = selected;
      setState(() {
        _selectedCountry = chosen;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFD),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFDFDFD),
        leading: Navigator.of(context).canPop() ? const BackButton() : null,
        leadingWidth: 56,
        actions: kDebugMode
            ? [
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AuthRoutes.demo),
                  child: const Text('Try a demo'),
                ),
              ]
            : null,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  'assets/brand/PGPulse_app_icon_512.png',
                  width: 42,
                  height: 42,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              height: 46,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F1F1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeButton(
                      label: 'Sign up',
                      selected: !_login,
                      onTap: () => setState(() {
                        _login = false;
                        _error = null;
                      }),
                    ),
                  ),
                  Expanded(
                    child: _ModeButton(
                      label: 'Log in',
                      selected: _login,
                      onTap: () => setState(() {
                        _login = true;
                        _error = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Get Started now',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: const Color(0xFF111111),
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'All accounts and sign-in stay on this device',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF9A9A9A), fontSize: 11),
            ),
            const SizedBox(height: 18),
            if (!_login) ...[
              _AuthField(hint: 'Full Name', controller: _nameController),
              const SizedBox(height: 10),
              _AuthField(
                hint: 'Email',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 10),
            ] else ...[
              _AuthField(
                hint: 'Email',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 10),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CountryCodeBox(
                  country: _selectedCountry,
                  onTap: _openCountryPicker,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AuthField(
                    hint: 'Phone Number',
                    controller: _phoneController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.vacant, fontSize: 12),
                ),
              ),
            const SizedBox(height: 10),
            _AuthField(
              hint: 'Password',
              controller: _passwordController,
              obscureText: !_passwordVisible,
              suffix: IconButton(
                onPressed: () =>
                    setState(() => _passwordVisible = !_passwordVisible),
                icon: Icon(
                  _passwordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 17,
                ),
              ),
            ),
            if (_login)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _showOfflineMessage('Password reset'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF111111),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: _login ? 'Log in' : 'Sign up',
              onPressed: _continue,
              busy: _busy,
              backgroundColor: const Color(0xFF111111),
            ),
            if (!_login) ...[
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AuthRoutes.ownerEnquiry),
                  child: const Text('Are you a PG Owner?'),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'By signing up, you agree to ',
                    style: TextStyle(fontSize: 12),
                  ),
                  TextButton(
                    onPressed: () => _openLegalDocument(LegalDocument.terms),
                    child: const Text('Terms & Conditions'),
                  ),
                  const Text(' and ', style: TextStyle(fontSize: 12)),
                  TextButton(
                    onPressed: () => _openLegalDocument(LegalDocument.privacy),
                    child: const Text('Privacy Policy'),
                  ),
                ],
              ),
            ],
            if (_login) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _showOfflineMessage('Google sign-in'),
                icon: const Text(
                  'G',
                  style: TextStyle(
                    color: Color(0xFF4285F4),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                label: const Text('Continue with Google'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _showOfflineMessage('Apple sign-in'),
                icon: const Icon(Icons.apple, color: Colors.black),
                label: const Text('Continue with Apple'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openLegalDocument(LegalDocument document) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LegalDocumentScreen(document: document),
      ),
    );
  }
}

class _CountryCodeBox extends StatelessWidget {
  const _CountryCodeBox({required this.country, required this.onTap});

  final Country country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(country.flag, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 5),
            Text(
              '+${country.fullCountryCode}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF111111)),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: Color(0xFF777777),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountryPickerContent extends StatefulWidget {
  const _CountryPickerContent({
    required this.selectedCountry,
    required this.onSelected,
  });

  final Country selectedCountry;
  final ValueChanged<Country> onSelected;

  @override
  State<_CountryPickerContent> createState() => _CountryPickerContentState();
}

class _CountryPickerContentState extends State<_CountryPickerContent> {
  final _searchController = TextEditingController();
  late final List<Country> _orderedCountries;
  List<Country> _filteredCountries = [];

  @override
  void initState() {
    super.initState();
    final india = countries.where((country) => country.code == 'IN').toList();
    final others = countries.where((country) => country.code != 'IN').toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    _orderedCountries = [...india, ...others];
    _filteredCountries = _orderedCountries;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String query) {
    final normalized = query.trim().toLowerCase().replaceAll('+', '');
    setState(() {
      _filteredCountries = normalized.isEmpty
          ? _orderedCountries
          : _orderedCountries.where((country) {
              return country.name.toLowerCase().contains(normalized) ||
                  country.fullCountryCode.contains(normalized);
            }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Search country or dial code',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: _filteredCountries.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, indent: 16, endIndent: 16),
            itemBuilder: (context, index) {
              final country = _filteredCountries[index];
              final selected = country.code == widget.selectedCountry.code;
              return ListTile(
                leading: Text(
                  country.flag,
                  style: const TextStyle(fontSize: 22),
                ),
                title: Text(country.name),
                subtitle: Text('+${country.fullCountryCode}'),
                trailing: selected
                    ? const Icon(Icons.check, color: Color(0xFF111111))
                    : null,
                onTap: () => widget.onSelected(country),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: selected
              ? Border.all(color: const Color(0xFF111111), width: 1.2)
              : null,
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 5,
                    offset: Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? const Color(0xFF111111) : const Color(0xFF777777),
          ),
        ),
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
    this.suffix,
  });

  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF111111)),
        ),
        suffixIcon: suffix,
      ),
    );
  }
}
