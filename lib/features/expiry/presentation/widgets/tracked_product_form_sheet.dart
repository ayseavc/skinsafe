import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/clock_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/repositories/repository_providers.dart';
import '../../../../domain/models/product.dart';
import '../../../../domain/models/tracked_product.dart';
import '../../application/tracked_products_controller.dart';

/// Yeni ürün eklemek veya mevcut takip ürününü düzenlemek için bottom-sheet açar.
Future<TrackedProduct?> showTrackedProductFormSheet(
  BuildContext context, {
  TrackedProduct? existing,
}) {
  return showModalBottomSheet<TrackedProduct>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _TrackedProductFormSheet(existing: existing),
  );
}

enum _ExpiryInputMode { pao, directDate }

class _TrackedProductFormSheet extends ConsumerStatefulWidget {
  const _TrackedProductFormSheet({this.existing});

  final TrackedProduct? existing;

  @override
  ConsumerState<_TrackedProductFormSheet> createState() =>
      _TrackedProductFormSheetState();
}

class _TrackedProductFormSheetState
    extends ConsumerState<_TrackedProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _categoryController;
  late final TextEditingController _notesController;

  late String _barcode;
  late DateTime _openedAt;
  late _ExpiryInputMode _mode;
  late int _selectedPao;
  late DateTime _directExpiryDate;
  bool _saving = false;

  static const List<int> _paoOptions = [6, 12, 24];

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final existing = widget.existing;

    _nameController = TextEditingController(text: existing?.productName ?? '');
    _brandController = TextEditingController(text: existing?.brand ?? '');
    _categoryController = TextEditingController(text: existing?.category ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _barcode = existing?.barcode ?? '';

    if (existing != null) {
      _openedAt = DateTime(
        existing.openedAt.year,
        existing.openedAt.month,
        existing.openedAt.day,
      );
      if (existing.paoMonths != null &&
          _paoOptions.contains(existing.paoMonths)) {
        _mode = _ExpiryInputMode.pao;
        _selectedPao = existing.paoMonths!;
      } else {
        _mode = _ExpiryInputMode.directDate;
        _selectedPao = 12;
      }
      _directExpiryDate = DateTime(
        existing.expiryDate.year,
        existing.expiryDate.month,
        existing.expiryDate.day,
      );
    } else {
      _openedAt = today;
      _mode = _ExpiryInputMode.pao;
      _selectedPao = 12;
      _directExpiryDate = TrackedProduct.calculateExpiryFromPao(today, 12);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _categoryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _resolvedExpiry => _mode == _ExpiryInputMode.pao
      ? TrackedProduct.calculateExpiryFromPao(_openedAt, _selectedPao)
      : _directExpiryDate;

  Future<void> _pickCatalogProduct() async {
    final products = ref.read(productRepositoryProvider).getAll();
    final selected = await showDialog<Product>(
      context: context,
      builder: (_) => _CatalogPickerDialog(products: products),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _nameController.text = selected.name;
      _brandController.text = selected.brand;
      _categoryController.text = selected.category;
      _barcode = selected.barcode;
    });
  }

  Future<void> _pickOpenedAt() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _openedAt,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'Açılış Tarihini Seç',
      cancelText: 'İptal',
      confirmText: 'Seç',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _openedAt = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _pickDirectExpiryDate() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _directExpiryDate,
      firstDate: DateTime(now.year - 3, 1, 1),
      lastDate: DateTime(now.year + 10, 12, 31),
      helpText: 'Son Kullanım Tarihini Seç',
      cancelText: 'İptal',
      confirmText: 'Seç',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _directExpiryDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final now = ref.read(clockProvider)();
    final existing = widget.existing;
    final trimmedNotes = _notesController.text.trim();

    final tracked = TrackedProduct(
      id: existing?.id ?? 'trk_${now.microsecondsSinceEpoch}',
      barcode: _barcode,
      productName: _nameController.text.trim(),
      brand: _brandController.text.trim(),
      category: _categoryController.text.trim(),
      openedAt: _openedAt,
      paoMonths: _mode == _ExpiryInputMode.pao ? _selectedPao : null,
      expiryDate: _resolvedExpiry,
      notes: trimmedNotes.isEmpty ? null : trimmedNotes,
    );

    await ref.read(trackedProductsProvider.notifier).upsert(tracked);
    if (mounted) {
      Navigator.of(context).pop(tracked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isEditing = widget.existing != null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEditing ? 'Ürünü Düzenle' : 'Yeni Ürün Ekle',
                        style: textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Kapat',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (!isEditing) ...[
                  OutlinedButton.icon(
                    onPressed: _pickCatalogProduct,
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Katalogdan Hızlı Seç'),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Ürün Adı *',
                    hintText: 'Örn: Hydra Boost Nemlendirici Jel',
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Lütfen ürün adını gir.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _brandController,
                        decoration: const InputDecoration(
                          labelText: 'Marka',
                          hintText: 'Örn: PureSkin',
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _categoryController,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          hintText: 'Örn: Serum',
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DateSelectorTile(
                  label: 'Açılış Tarihi',
                  valueText: formatTurkishDate(_openedAt),
                  icon: Icons.event_available_outlined,
                  onTap: _pickOpenedAt,
                ),
                const SizedBox(height: 14),
                Text(
                  'Son Kullanım Tarihi Belirleme',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('PAO ile Hesapla'),
                      selected: _mode == _ExpiryInputMode.pao,
                      onSelected: (_) {
                        setState(() => _mode = _ExpiryInputMode.pao);
                      },
                      selectedColor: AppColors.primarySage,
                      labelStyle: TextStyle(
                        color: _mode == _ExpiryInputMode.pao
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Doğrudan SKT Seç'),
                      selected: _mode == _ExpiryInputMode.directDate,
                      onSelected: (_) {
                        setState(() {
                          _directExpiryDate = _resolvedExpiry;
                          _mode = _ExpiryInputMode.directDate;
                        });
                      },
                      selectedColor: AppColors.primarySage,
                      labelStyle: TextStyle(
                        color: _mode == _ExpiryInputMode.directDate
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_mode == _ExpiryInputMode.pao) ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final months in _paoOptions)
                        ChoiceChip(
                          label: Text('$months Ay'),
                          selected: _selectedPao == months,
                          onSelected: (_) {
                            setState(() => _selectedPao = months);
                          },
                          selectedColor: AppColors.primarySage,
                          labelStyle: TextStyle(
                            color: _selectedPao == months
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softSageSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderSage),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 18,
                          color: AppColors.primarySageDark,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Tahmini SKT: ${formatTurkishDate(_resolvedExpiry)}',
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.primarySageDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else
                  _DateSelectorTile(
                    label: 'Son Kullanım Tarihi (SKT)',
                    valueText: formatTurkishDate(_directExpiryDate),
                    icon: Icons.event_outlined,
                    onTap: _pickDirectExpiryDate,
                  ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Not (isteğe bağlı)',
                    hintText: 'Örn: Sabah rutininde kullanıyorum',
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: Text(isEditing ? 'Değişiklikleri Kaydet' : 'Kaydet'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateSelectorTile extends StatelessWidget {
  const _DateSelectorTile({
    required this.label,
    required this.valueText,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.lightMintCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderSage),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primarySageDark, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.bodySmall),
                  Text(valueText, style: textTheme.titleSmall),
                ],
              ),
            ),
            const Icon(
              Icons.edit_calendar_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogPickerDialog extends StatefulWidget {
  const _CatalogPickerDialog({required this.products});

  final List<Product> products;

  @override
  State<_CatalogPickerDialog> createState() => _CatalogPickerDialogState();
}

class _CatalogPickerDialogState extends State<_CatalogPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final normalized = _query.trim().toLowerCase();
    final filtered = normalized.isEmpty
        ? widget.products
        : widget.products.where((p) {
            return p.name.toLowerCase().contains(normalized) ||
                p.brand.toLowerCase().contains(normalized) ||
                p.category.toLowerCase().contains(normalized);
          }).toList();

    return AlertDialog(
      title: const Text('Katalogdan Ürün Seç'),
      content: SizedBox(
        width: double.maxFinite,
        height: 360,
        child: Column(
          children: [
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Ürün veya marka ara...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('Eşleşen ürün bulunamadı.'))
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (ctx, index) {
                        final product = filtered[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(product.name),
                          subtitle: Text(
                            '${product.brand} • ${product.category}',
                          ),
                          onTap: () => Navigator.of(ctx).pop(product),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
      ],
    );
  }
}
