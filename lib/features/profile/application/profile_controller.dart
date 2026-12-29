import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/sensitivity_level.dart';
import '../../../domain/models/skin_type.dart';
import '../../../domain/models/user_skin_profile.dart';

/// Profil ekranında otomatik odaklanılacak bölüm.
enum ProfileFocusSection { none, skinType, allergens }

class ProfileFocusNotifier extends Notifier<ProfileFocusSection> {
  @override
  ProfileFocusSection build() => ProfileFocusSection.none;

  void focus(ProfileFocusSection section) {
    state = section;
  }

  void clear() {
    state = ProfileFocusSection.none;
  }
}

final profileFocusSectionProvider =
    NotifierProvider<ProfileFocusNotifier, ProfileFocusSection>(
      ProfileFocusNotifier.new,
    );

/// Kullanıcı cilt profilini ve onboarding durumunu yöneten AsyncNotifier.
class ProfileController extends AsyncNotifier<UserSkinProfile> {
  @override
  Future<UserSkinProfile> build() {
    return ref.read(profileRepositoryProvider).loadProfile();
  }

  Future<void> saveProfile(UserSkinProfile profile) async {
    final cleanedName = profile.displayName.trim().isEmpty
        ? UserSkinProfile.defaultProfile.displayName
        : profile.displayName.trim();
    final sanitized = profile.copyWith(displayName: cleanedName);
    await ref.read(profileRepositoryProvider).saveProfile(sanitized);
    state = AsyncData(sanitized);
  }

  Future<void> completeOnboarding({
    required String displayName,
    required SkinType skinType,
    required SensitivityLevel sensitivityLevel,
    required List<String> allergens,
  }) async {
    final profile = UserSkinProfile(
      displayName: displayName.trim().isEmpty
          ? UserSkinProfile.defaultProfile.displayName
          : displayName.trim(),
      skinType: skinType,
      sensitivityLevel: sensitivityLevel,
      allergens: List<String>.from(allergens),
      onboardingCompleted: true,
    );
    await ref.read(profileRepositoryProvider).saveProfile(profile);
    state = AsyncData(profile);
  }

  Future<void> skipOnboarding({
    String? displayName,
    SkinType? skinType,
    SensitivityLevel? sensitivityLevel,
    List<String>? allergens,
  }) async {
    final current = state.value ?? UserSkinProfile.defaultProfile;
    final rawName = displayName?.trim();
    final resolvedName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : current.displayName;
    final skipped = current.copyWith(
      displayName: resolvedName,
      skinType: skinType ?? current.skinType,
      sensitivityLevel: sensitivityLevel ?? current.sensitivityLevel,
      allergens: allergens != null
          ? List<String>.from(allergens)
          : current.allergens,
      onboardingCompleted: true,
    );
    await ref.read(profileRepositoryProvider).saveProfile(skipped);
    state = AsyncData(skipped);
  }

  Future<void> resetProfile() async {
    await ref.read(profileRepositoryProvider).clearProfile();
    state = const AsyncData(UserSkinProfile.defaultProfile);
  }
}

final userProfileProvider =
    AsyncNotifierProvider<ProfileController, UserSkinProfile>(
      ProfileController.new,
    );
