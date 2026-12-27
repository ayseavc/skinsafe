import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/sensitivity_level.dart';
import '../../../domain/models/skin_type.dart';
import '../../../domain/models/user_skin_profile.dart';
import '../application/profile_controller.dart';

/// Kullanıcı cilt profili ve alerji yönetimi ekranı.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _customAllergenController =
      TextEditingController();
  final GlobalKey _skinTypeKey = GlobalKey();
  final GlobalKey _allergensKey = GlobalKey();

  bool _hydrated = false;
  bool _isSaving = false;
  SkinType _skinType = SkinType.normal;
  SensitivityLevel _sensitivity = SensitivityLevel.medium;
  final Set<String> _allergens = <String>{};

  @override
  void dispose() {
    _nameController.dispose();
    _customAllergenController.dispose();
    super.dispose();
  }

  void _hydrateFromProfile(UserSkinProfile profile) {
    if (_hydrated) return;
    _nameController.text =
        profile.displayName == UserSkinProfile.defaultProfile.displayName
        ? ''
        : profile.displayName;
    _skinType = profile.skinType;
    _sensitivity = profile.sensitivityLevel;
    _allergens
      ..clear()
      ..addAll(profile.allergens);
    _hydrated = true;
  }

  void _handleFocusRequest(ProfileFocusSection section) {
    if (section == ProfileFocusSection.none) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final targetContext = switch (section) {
        ProfileFocusSection.skinType => _skinTypeKey.currentContext,
        ProfileFocusSection.allergens => _allergensKey.currentContext,
        ProfileFocusSection.none => null,
      };
      if (targetContext != null) {
        Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      ref.read(profileFocusSectionProvider.notifier).clear();
    });
  }

  void _addCustomAllergen() {
    final value = _customAllergenController.text.trim();
    if (value.isEmpty) return;
    setState(() {
      _allergens.add(value);
      _customAllergenController.clear();
    });
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final updated = UserSkinProfile(
      displayName: _nameController.text.trim().isEmpty
          ? UserSkinProfile.defaultProfile.displayName
          : _nameController.text.trim(),
      skinType: _skinType,
      sensitivityLevel: _sensitivity,
      allergens: _allergens.toList(),
      onboardingCompleted: true,
    );
    await ref.read(userProfileProvider.notifier).saveProfile(updated);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cilt profilin kaydedildi.'),
        backgroundColor: AppColors.primarySageDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider);
    final focusSection = ref.watch(profileFocusSectionProvider);
    if (focusSection != ProfileFocusSection.none) {
      _handleFocusRequest(focusSection);
    }

    final textTheme = Theme.of(context).textTheme;
    final standardKeys = AppConstants.standardAllergens
        .map((e) => e.key)
        .toSet();
    final customAllergens = _allergens
        .where((key) => !standardKeys.contains(key))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.navProfileLabel)),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primarySage),
          ),
          error: (_, _) =>
              const Center(child: Text('Profil yüklenirken bir sorun oluştu.')),
          data: (profile) {
            _hydrateFromProfile(profile);

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  color: AppColors.softSageSurface,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceWhite,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            size: 30,
                            color: AppColors.primarySage,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cilt Profilim',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_skinType.labelTr} cilt • '
                                '${_sensitivity.labelTr} hassasiyet • '
                                '${_allergens.length} alerjen',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Ad Soyad', style: textTheme.titleSmall),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    hintText: 'Adını yaz (isteğe bağlı)',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  key: _skinTypeKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cilt Tipim', style: textTheme.titleMedium),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final type in SkinType.values)
                            ChoiceChip(
                              label: Text(type.labelTr),
                              selected: _skinType == type,
                              onSelected: (_) {
                                setState(() => _skinType = type);
                              },
                              selectedColor: AppColors.primarySage,
                              labelStyle: TextStyle(
                                color: _skinType == type
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text('Hassasiyet Düzeyi', style: textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final level in SensitivityLevel.values)
                      ChoiceChip(
                        label: Text(level.labelTr),
                        selected: _sensitivity == level,
                        onSelected: (_) {
                          setState(() => _sensitivity = level);
                        },
                        selectedColor: AppColors.primarySage,
                        labelStyle: TextStyle(
                          color: _sensitivity == level
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  key: _allergensKey,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.health_and_safety_outlined,
                                color: AppColors.primarySageDark,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Alerji Profilim',
                                style: textTheme.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Seçtiğin maddeler analiz raporunda riskli uyarı '
                            'olarak vurgulanır.',
                            style: textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final option
                                  in AppConstants.standardAllergens)
                                FilterChip(
                                  label: Text(option.labelTr),
                                  selected: _allergens.contains(option.key),
                                  onSelected: (selected) {
                                    setState(() {
                                      if (selected) {
                                        _allergens.add(option.key);
                                      } else {
                                        _allergens.remove(option.key);
                                      }
                                    });
                                  },
                                  selectedColor: AppColors.risky,
                                  checkmarkColor: Colors.white,
                                  labelStyle: TextStyle(
                                    color: _allergens.contains(option.key)
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _customAllergenController,
                                  onSubmitted: (_) => _addCustomAllergen(),
                                  decoration: const InputDecoration(
                                    labelText: 'Özel alerjen',
                                    hintText: 'Örn: lanolin',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _addCustomAllergen,
                                child: const Text('Ekle'),
                              ),
                            ],
                          ),
                          if (customAllergens.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final item in customAllergens)
                                  InputChip(
                                    label: Text(item),
                                    onDeleted: () {
                                      setState(() => _allergens.remove(item));
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveProfile,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    _isSaving ? 'Kaydediliyor...' : 'Değişiklikleri Kaydet',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
