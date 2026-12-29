import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/analysis_result.dart';
import '../../../domain/models/user_skin_profile.dart';
import '../../analysis/presentation/product_analysis_screen.dart';
import '../../profile/application/profile_controller.dart';

/// Aktif kullanıcı cilt profiline göre dinamik skorlanan ürün önerileri ekranı.
class RecommendationsScreen extends ConsumerStatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  ConsumerState<RecommendationsScreen> createState() =>
      _RecommendationsScreenState();
}

class _RecommendationsScreenState extends ConsumerState<RecommendationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategory;
  bool _onlyCompatible = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = null;
      _onlyCompatible = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile =
        ref.watch(userProfileProvider).value ?? UserSkinProfile.defaultProfile;
    final productRepo = ref.read(productRepositoryProvider);
    final dictionary = ref.read(ingredientRepositoryProvider).getAll();
    final engine = ref.read(skinAnalysisEngineProvider);
    final parser = ref.read(inciParserProvider);

    final categories = productRepo.getCategories();
    final allProducts = productRepo.getAll();
    final foldedQuery = parser.foldDiacritics(_query);

    final scored =
        allProducts
            .map(
              (product) => engine.analyze(
                product: product,
                profile: profile,
                dictionary: dictionary,
              ),
            )
            .toList()
          ..sort((a, b) {
            final byScore = b.compatibilityScore.compareTo(
              a.compatibilityScore,
            );
            if (byScore != 0) return byScore;
            return a.product.name.compareTo(b.product.name);
          });

    final filtered = scored.where((result) {
      if (_onlyCompatible &&
          (result.verdict != CompatibilityVerdict.uygun ||
              result.allergyWarnings.isNotEmpty ||
              result.isLowCoverage ||
              result.isInsufficientData)) {
        return false;
      }
      if (_selectedCategory != null &&
          result.product.category != _selectedCategory) {
        return false;
      }
      if (foldedQuery.isNotEmpty) {
        final nameHit = parser
            .foldDiacritics(result.product.name)
            .contains(foldedQuery);
        final brandHit = parser
            .foldDiacritics(result.product.brand)
            .contains(foldedQuery);
        final categoryHit = parser
            .foldDiacritics(result.product.category)
            .contains(foldedQuery);
        if (!nameHit && !brandHit && !categoryHit) return false;
      }
      return true;
    }).toList();

    final textTheme = Theme.of(context).textTheme;
    final allergenText = profile.allergens.isEmpty
        ? 'alerjen seçili değil'
        : '${profile.allergens.length} alerjen aktif';

    return Scaffold(
      appBar: AppBar(title: const Text('Önerilen Ürünler')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Profil özeti kartı
            Card(
              color: AppColors.softSageSurface,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_outlined,
                        color: AppColors.primarySageDark,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${profile.skinType.labelTr} cilt • '
                            '${profile.sensitivityLevel.labelTr} hassasiyet • '
                            '$allergenText',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Kayıtlı katalog ve taradığın ürünlerden cildine en uyumlular',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Arama kutusu
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Ürün adı veya marka ara...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                        tooltip: 'Aramayı Temizle',
                      ),
              ),
            ),
            const SizedBox(height: 10),

            // Sadece Cildime Uygunlar aç/kapa filtresi
            Card(
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                title: Text(
                  'Sadece Cildime Uygunlar',
                  style: textTheme.titleSmall,
                ),
                subtitle: Text(
                  'Alerjen içermeyen ve skoru 75+ olan ürünler',
                  style: textTheme.bodySmall,
                ),
                value: _onlyCompatible,
                activeThumbColor: AppColors.primarySage,
                onChanged: (value) => setState(() => _onlyCompatible = value),
              ),
            ),
            const SizedBox(height: 10),

            // Dinamik kategori filtreleri
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Tümü'),
                    selected: _selectedCategory == null,
                    onSelected: (_) => setState(() => _selectedCategory = null),
                    selectedColor: AppColors.primarySage,
                    labelStyle: TextStyle(
                      color: _selectedCategory == null
                          ? Colors.white
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  for (final category in categories) ...[
                    ChoiceChip(
                      label: Text(category),
                      selected: _selectedCategory == category,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = category),
                      selectedColor: AppColors.primarySage,
                      labelStyle: TextStyle(
                        color: _selectedCategory == category
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            Text(
              '${filtered.length} ürün listeleniyor',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 10),

            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.filter_alt_off_outlined,
                        size: 40,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Seçili filtrelere uygun ürün bulunamadı.',
                        textAlign: TextAlign.center,
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _clearFilters,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Filtreleri Temizle'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final item in filtered) ...[
                _RecommendationCard(
                  result: item,
                  profile: profile,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProductAnalysisScreen(result: item),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.result,
    required this.profile,
    required this.onTap,
  });

  final AnalysisResult result;
  final UserSkinProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (badgeColor, badgeSurface) = switch (result.verdict) {
      CompatibilityVerdict.uygun => (AppColors.safe, AppColors.safeSurface),
      CompatibilityVerdict.dikkatliKullan => (
        AppColors.caution,
        AppColors.cautionSurface,
      ),
      CompatibilityVerdict.uygunDegil => (
        AppColors.risky,
        AppColors.riskySurface,
      ),
      CompatibilityVerdict.insufficientData => (
        AppColors.textSecondary,
        AppColors.softSageSurface,
      ),
    };

    final beneficialNames = result.safeIngredients
        .where((i) => i.beneficialFor.contains(profile.skinType))
        .take(3)
        .map((i) => i.turkishName)
        .toList();

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: badgeSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.3),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      result.verdict == CompatibilityVerdict.insufficientData
                          ? '—'
                          : '${result.compatibilityScore}',
                      style: textTheme.titleMedium?.copyWith(color: badgeColor),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(result.product.name, style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          '${result.product.brand} • ${result.product.category}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      result.verdict.labelTr,
                      style: textTheme.labelMedium?.copyWith(color: badgeColor),
                    ),
                  ),
                ],
              ),
              if (beneficialNames.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Öne çıkanlar: ${beneficialNames.join(', ')}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.primarySageDark,
                  ),
                ),
              ],
              if (result.allergyWarnings.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 15,
                      color: AppColors.risky,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${result.allergyWarnings.length} alerjen uyarısı tespit edildi',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.risky,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
