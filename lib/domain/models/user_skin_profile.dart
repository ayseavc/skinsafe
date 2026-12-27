import 'sensitivity_level.dart';
import 'skin_type.dart';

/// Kullanıcının kişiselleştirilmiş cilt profili.
class UserSkinProfile {
  const UserSkinProfile({
    required this.displayName,
    required this.skinType,
    required this.sensitivityLevel,
    required this.allergens,
    required this.onboardingCompleted,
  });

  final String displayName;
  final SkinType skinType;
  final SensitivityLevel sensitivityLevel;
  final List<String> allergens;
  final bool onboardingCompleted;

  static const UserSkinProfile defaultProfile = UserSkinProfile(
    displayName: 'SkinSafe Kullanıcısı',
    skinType: SkinType.normal,
    sensitivityLevel: SensitivityLevel.medium,
    allergens: <String>[],
    onboardingCompleted: false,
  );

  UserSkinProfile copyWith({
    String? displayName,
    SkinType? skinType,
    SensitivityLevel? sensitivityLevel,
    List<String>? allergens,
    bool? onboardingCompleted,
  }) {
    return UserSkinProfile(
      displayName: displayName ?? this.displayName,
      skinType: skinType ?? this.skinType,
      sensitivityLevel: sensitivityLevel ?? this.sensitivityLevel,
      allergens: allergens ?? this.allergens,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
    'displayName': displayName,
    'skinType': skinType.name,
    'sensitivityLevel': sensitivityLevel.name,
    'allergens': allergens,
    'onboardingCompleted': onboardingCompleted,
  };

  factory UserSkinProfile.fromJson(Map<String, dynamic> json) {
    final rawAllergens = json['allergens'];
    return UserSkinProfile(
      displayName: (json['displayName'] as String?)?.trim().isNotEmpty == true
          ? (json['displayName'] as String).trim()
          : defaultProfile.displayName,
      skinType: SkinType.fromKey(json['skinType'] as String?),
      sensitivityLevel: SensitivityLevel.fromKey(
        json['sensitivityLevel'] as String?,
      ),
      allergens: rawAllergens is List
          ? rawAllergens.map((item) => item.toString()).toList()
          : <String>[],
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
    );
  }
}
