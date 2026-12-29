import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/sensitivity_level.dart';
import '../../../domain/models/skin_type.dart';
import '../../profile/application/profile_controller.dart';

/// Çok adımlı ilk açılış ve profil kurulum ekranı.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 4;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _customAllergenController =
      TextEditingController();

  int _currentStep = 0;
  SkinType _selectedSkinType = SkinType.normal;
  SensitivityLevel _selectedSensitivity = SensitivityLevel.medium;
  final Set<String> _selectedAllergens = <String>{};
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _customAllergenController.dispose();
    super.dispose();
  }

  Future<void> _skip() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    await ref
        .read(userProfileProvider.notifier)
        .skipOnboarding(
          displayName: _nameController.text,
          skinType: _selectedSkinType,
          sensitivityLevel: _selectedSensitivity,
          allergens: _selectedAllergens.toList(),
        );
    if (mounted) setState(() => _isSaving = false);
  }

  Future<void> _complete() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    await ref
        .read(userProfileProvider.notifier)
        .completeOnboarding(
          displayName: _nameController.text,
          skinType: _selectedSkinType,
          sensitivityLevel: _selectedSensitivity,
          allergens: _selectedAllergens.toList(),
        );
    if (mounted) setState(() => _isSaving = false);
  }

  void _addCustomAllergen() {
    final value = _customAllergenController.text.trim();
    if (value.isEmpty) return;
    setState(() {
      _selectedAllergens.add(value);
      _customAllergenController.clear();
    });
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _complete();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_currentStep + 1) / _totalSteps;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (_currentStep > 0)
                    IconButton(
                      onPressed: _isSaving ? null : _previousStep,
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Geri',
                    )
                  else
                    const SizedBox(width: 48),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppColors.softSageSurface,
                        color: AppColors.primarySage,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Adım ${_currentStep + 1} / $_totalSteps',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: switch (_currentStep) {
                    0 => _buildWelcomeStep(context),
                    1 => _buildSkinTypeStep(context),
                    2 => _buildSensitivityStep(context),
                    _ => _buildAllergensStep(context),
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (_currentStep == 0) ...[
                ElevatedButton(
                  onPressed: _isSaving ? null : _nextStep,
                  child: const Text('Profili Oluşturmaya Başla'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _isSaving ? null : _skip,
                  child: const Text('Varsayılanla Hızlı Başla'),
                ),
              ] else ...[
                ElevatedButton(
                  onPressed: _isSaving ? null : _nextStep,
                  child: Text(
                    _currentStep == _totalSteps - 1
                        ? 'Kurulumu Tamamla'
                        : 'Devam Et',
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _isSaving ? null : _complete,
                  child: const Text('Mevcut Seçimlerle Tamamla'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const features = [
      (
        icon: Icons.science_outlined,
        title: 'Ürün içeriklerini analiz et',
        subtitle: 'INCI listelerini sade ve anlaşılır Türkçe özetlerle gör.',
      ),
      (
        icon: Icons.health_and_safety_outlined,
        title: 'Alerji risklerini öğren',
        subtitle: 'Hassas olduğun maddeler üründe varsa anında uyarı al.',
      ),
      (
        icon: Icons.spa_outlined,
        title: 'Cilt tipine uygun seçimler yap',
        subtitle:
            'Cilt profilinle uyumluluk skorunu saniyeler içinde karşılaştır.',
      ),
      (
        icon: Icons.calendar_today_outlined,
        title: 'Son kullanım tarihlerini takip et',
        subtitle: 'Açılmış ürünlerinin PAO sürelerini ve kalan günlerini izle.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppColors.softSageSurface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderSage, width: 2),
            ),
            child: const Icon(
              Icons.eco_rounded,
              size: 44,
              color: AppColors.primarySage,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'SkinSafe’e Hoş Geldin',
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          AppConstants.appSubtitle,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        for (final feature in features) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.softSageSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      feature.icon,
                      color: AppColors.primarySageDark,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(feature.title, style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(feature.subtitle, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildSkinTypeStep(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Seni Tanıyalım', style: textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'Sana daha doğru cilt uyumluluk skorları sunabilmemiz için adını ve '
          'cilt tipini seç.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _nameController,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Adın (isteğe bağlı)',
            hintText: 'Örn: Elif',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 20),
        Text('Cilt Tipin', style: textTheme.titleMedium),
        const SizedBox(height: 10),
        for (final type in SkinType.values) ...[
          _SelectableOptionCard(
            title: type.labelTr,
            subtitle: _skinTypeDescription(type),
            selected: _selectedSkinType == type,
            onTap: () => setState(() => _selectedSkinType = type),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildSensitivityStep(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hassasiyet Düzeyin', style: textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'Parfüm, alkol ve koruyucu gibi potansiyel tahriş edici maddelere '
          'karşı cilt hassasiyetini belirle.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        for (final level in SensitivityLevel.values) ...[
          _SelectableOptionCard(
            title: level.labelTr,
            subtitle: _sensitivityDescription(level),
            selected: _selectedSensitivity == level,
            onTap: () => setState(() => _selectedSensitivity = level),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildAllergensStep(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final standardKeys = AppConstants.standardAllergens
        .map((e) => e.key)
        .toSet();
    final customAllergens = _selectedAllergens
        .where((key) => !standardKeys.contains(key))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Alerji Profilim', style: textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'Kaçınmak istediğin içerik gruplarını seç. Analiz sırasında bu '
          'maddeler kırmızı uyarı olarak öne çıkarılır.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in AppConstants.standardAllergens)
              FilterChip(
                label: Text(option.labelTr),
                selected: _selectedAllergens.contains(option.key),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedAllergens.add(option.key);
                    } else {
                      _selectedAllergens.remove(option.key);
                    }
                  });
                },
                selectedColor: AppColors.primarySage,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: _selectedAllergens.contains(option.key)
                      ? Colors.white
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Özel Alerjen Ekle', style: textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customAllergenController,
                onSubmitted: (_) => _addCustomAllergen(),
                decoration: const InputDecoration(hintText: 'Örn: lanolin'),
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
              for (final custom in customAllergens)
                InputChip(
                  label: Text(custom),
                  onDeleted: () {
                    setState(() => _selectedAllergens.remove(custom));
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }

  String _skinTypeDescription(SkinType type) {
    return switch (type) {
      SkinType.oily => 'Gün içinde parlama ve fazla sebum eğilimi gösterir.',
      SkinType.dry => 'Gerginlik, pullanma ve yoğun nem ihtiyacı oluşur.',
      SkinType.combination => 'T bölgesi yağlı, yanaklar normal veya kurudur.',
      SkinType.sensitive => 'Kızarıklık ve dış etkenlere hızlı tepki verir.',
      SkinType.acneProne => 'Gözenek tıkanması ve sivilce oluşumuna açıktır.',
      SkinType.normal => 'Dengeli nem ve yağ oranına sahiptir.',
    };
  }

  String _sensitivityDescription(SensitivityLevel level) {
    return switch (level) {
      SensitivityLevel.low =>
        'Çoğu içerikle nadiren kızarıklık veya batma yaşarım.',
      SensitivityLevel.medium =>
        'Bazı koku veya güçlü aktifler hassasiyet yaratabilir.',
      SensitivityLevel.high =>
        'Parfüm, alkol ve koruyuculara karşı sık sık tepki veririm.',
    };
  }
}

class _SelectableOptionCard extends StatelessWidget {
  const _SelectableOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.softSageSurface : AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primarySage : AppColors.borderSage,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.primarySage : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
