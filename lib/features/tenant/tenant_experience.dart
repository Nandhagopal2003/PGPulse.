import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

final tenantExperienceProvider =
    NotifierProvider<TenantExperienceNotifier, TenantExperienceState>(
      TenantExperienceNotifier.new,
    );

abstract final class TenantExperienceKeys {
  static String profile(String userId) => 'tenant_profile_v1_$userId';
  static String onboardingComplete(String userId) =>
      'tenant_onboarding_complete_v1_$userId';
}

class TenantExperienceState {
  const TenantExperienceState({
    this.userId,
    this.profile,
    this.onboardingComplete = false,
  });

  final String? userId;
  final TenantProfile? profile;
  final bool onboardingComplete;

  bool get isComplete => profile != null && onboardingComplete;
}

class TenantProfile {
  const TenantProfile({
    required this.fullName,
    this.email,
    this.gender,
    required this.preferredCity,
    this.preferredArea,
    this.workplaceLocation,
    this.moveInDate,
    required this.accommodation,
    required this.occupation,
    this.monthlyBudget,
    required this.roomSharing,
    required this.foodPreference,
    this.facilities = const {},
    this.photoPath,
  });

  final String fullName;
  final String? email;
  final String? gender;
  final String preferredCity;
  final String? preferredArea;
  final String? workplaceLocation;
  final DateTime? moveInDate;
  final String accommodation;
  final String occupation;
  final int? monthlyBudget;
  final String roomSharing;
  final String foodPreference;
  final Set<String> facilities;
  final String? photoPath;

  Map<String, Object?> toJson() => {
    'fullName': fullName,
    'email': email,
    'gender': gender,
    'preferredCity': preferredCity,
    'preferredArea': preferredArea,
    'workplaceLocation': workplaceLocation,
    'moveInDate': moveInDate?.toIso8601String(),
    'accommodation': accommodation,
    'occupation': occupation,
    'monthlyBudget': monthlyBudget,
    'roomSharing': roomSharing,
    'foodPreference': foodPreference,
    'facilities': facilities.toList()..sort(),
    'photoPath': photoPath,
  };

  factory TenantProfile.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Expected a tenant profile object.');
    }

    String requiredString(String key) {
      final item = value[key];
      if (item is! String) {
        throw FormatException('Invalid tenant profile field: $key.');
      }
      return item;
    }

    String? optionalString(String key) {
      final item = value[key];
      if (item != null && item is! String) {
        throw FormatException('Invalid tenant profile field: $key.');
      }
      return item as String?;
    }

    final budget = value['monthlyBudget'];
    if (budget != null && budget is! int) {
      throw const FormatException('Invalid tenant profile budget.');
    }
    final rawMoveInDate = optionalString('moveInDate');
    final moveInDate = rawMoveInDate == null
        ? null
        : DateTime.tryParse(rawMoveInDate);
    if (rawMoveInDate != null && moveInDate == null) {
      throw const FormatException('Invalid tenant profile move-in date.');
    }
    final rawFacilities = value['facilities'];
    if (rawFacilities is! List ||
        rawFacilities.any((item) => item is! String)) {
      throw const FormatException('Invalid tenant profile facilities.');
    }

    return TenantProfile(
      fullName: requiredString('fullName'),
      email: optionalString('email'),
      gender: optionalString('gender'),
      preferredCity: requiredString('preferredCity'),
      preferredArea: optionalString('preferredArea'),
      workplaceLocation: optionalString('workplaceLocation'),
      moveInDate: moveInDate,
      accommodation: requiredString('accommodation'),
      occupation: requiredString('occupation'),
      monthlyBudget: budget as int?,
      roomSharing: requiredString('roomSharing'),
      foodPreference: requiredString('foodPreference'),
      facilities: rawFacilities.cast<String>().toSet(),
      photoPath: optionalString('photoPath'),
    );
  }
}

class TenantExperienceNotifier extends Notifier<TenantExperienceState> {
  @override
  TenantExperienceState build() {
    final user = ref.watch(authProvider);
    if (user == null || user.role != UserRole.tenant) {
      return const TenantExperienceState();
    }

    final prefs = ref.watch(sharedPreferencesProvider);
    final rawProfile = prefs.getString(
      TenantExperienceKeys.profile(user.phone),
    );
    TenantProfile? profile;
    if (rawProfile != null) {
      try {
        profile = TenantProfile.fromJson(jsonDecode(rawProfile));
      } on FormatException catch (error, stackTrace) {
        _reportReadError(error, stackTrace);
      } on TypeError catch (error, stackTrace) {
        _reportReadError(error, stackTrace);
      }
    }

    return TenantExperienceState(
      userId: user.phone,
      profile: profile,
      onboardingComplete:
          prefs.getBool(TenantExperienceKeys.onboardingComplete(user.phone)) ??
          false,
    );
  }

  Future<void> saveProfile(TenantProfile profile) async {
    final user = ref.read(authProvider);
    if (user == null || user.role != UserRole.tenant) {
      throw StateError('A signed-in tenant is required to save this profile.');
    }

    final saved = await ref
        .read(sharedPreferencesProvider)
        .setString(
          TenantExperienceKeys.profile(user.phone),
          jsonEncode(profile.toJson()),
        );
    if (!saved) {
      throw StateError('Could not save your profile on this device.');
    }

    state = TenantExperienceState(
      userId: user.phone,
      profile: profile,
      onboardingComplete: state.onboardingComplete,
    );
  }

  Future<void> completeOnboarding() async {
    final user = ref.read(authProvider);
    if (user == null ||
        user.role != UserRole.tenant ||
        state.profile == null ||
        state.userId != user.phone) {
      throw StateError('Complete your tenant profile before continuing.');
    }

    final saved = await ref
        .read(sharedPreferencesProvider)
        .setBool(TenantExperienceKeys.onboardingComplete(user.phone), true);
    if (!saved) {
      throw StateError('Could not save onboarding progress on this device.');
    }

    state = TenantExperienceState(
      userId: user.phone,
      profile: state.profile,
      onboardingComplete: true,
    );
  }

  void _reportReadError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'local tenant profile',
        context: ErrorDescription(
          'while reading this tenant profile; the setup form will be shown',
        ),
      ),
    );
  }
}
