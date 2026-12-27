import '../../domain/models/ingredient.dart';
import '../../domain/models/safety_level.dart';
import '../../domain/services/inci_parser.dart';
import '../seed/ingredients_seed.dart';

/// Yerel INCI içerik sözlüğü repository'si.
class IngredientRepository {
  IngredientRepository({List<Ingredient>? ingredients, InciParser? parser})
    : _ingredients = List<Ingredient>.unmodifiable(
        ingredients ?? kSeedIngredients,
      ),
      _parser = parser ?? const InciParser() {
    for (final ingredient in _ingredients) {
      _byId[ingredient.id] = ingredient;
      for (final candidate in _parser.buildLookupCandidates(
        ingredient.inciName,
      )) {
        _byNormalizedName.putIfAbsent(candidate, () => ingredient);
      }
      _byNormalizedName.putIfAbsent(
        _parser.normalize(ingredient.turkishName),
        () => ingredient,
      );
      for (final alias in ingredient.aliases) {
        for (final candidate in _parser.buildLookupCandidates(alias)) {
          _byNormalizedName.putIfAbsent(candidate, () => ingredient);
        }
      }
    }
  }

  final List<Ingredient> _ingredients;
  final InciParser _parser;
  final Map<String, Ingredient> _byId = {};
  final Map<String, Ingredient> _byNormalizedName = {};

  List<Ingredient> getAll() => _ingredients;

  Ingredient? getById(String id) => _byId[id];

  Ingredient? findByInciOrAlias(String query) {
    for (final candidate in _parser.buildLookupCandidates(query)) {
      final hit = _byNormalizedName[candidate];
      if (hit != null) return hit;
    }
    return null;
  }

  List<Ingredient> filterBySafety(SafetyLevel level) {
    return _ingredients.where((item) => item.baseSafety == level).toList();
  }

  List<Ingredient> search(String query, {SafetyLevel? safetyFilter}) {
    final foldedQuery = _parser.foldDiacritics(query);
    final exactCandidateHit = foldedQuery.isEmpty
        ? null
        : findByInciOrAlias(query);

    return _ingredients.where((ingredient) {
      if (safetyFilter != null && ingredient.baseSafety != safetyFilter) {
        return false;
      }
      if (foldedQuery.isEmpty) return true;

      if (exactCandidateHit != null && exactCandidateHit.id == ingredient.id) {
        return true;
      }
      if (_parser.foldDiacritics(ingredient.inciName).contains(foldedQuery)) {
        return true;
      }
      if (_parser
          .foldDiacritics(ingredient.turkishName)
          .contains(foldedQuery)) {
        return true;
      }
      if (_parser.foldDiacritics(ingredient.functionTr).contains(foldedQuery)) {
        return true;
      }
      return ingredient.aliases.any(
        (alias) => _parser.foldDiacritics(alias).contains(foldedQuery),
      );
    }).toList();
  }
}
