import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/inci_parser.dart';

void main() {
  const parser = InciParser();

  const sampleDictionary = [
    Ingredient(
      id: 'aqua',
      inciName: 'Aqua',
      turkishName: 'Su',
      aliases: ['Water', 'Eau'],
      functionTr: 'Çözücü',
      baseSafety: SafetyLevel.safe,
      descriptionTr: 'Temel çözücü.',
      beneficialFor: [],
      avoidFor: [],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'niacinamide',
      inciName: 'Niacinamide',
      turkishName: 'Niasinamid',
      aliases: ['Vitamin B3'],
      functionTr: 'Aktif bileşen',
      baseSafety: SafetyLevel.safe,
      descriptionTr: 'Bariyer ve gözenek desteği.',
      beneficialFor: [SkinType.oily, SkinType.acneProne],
      avoidFor: [],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'parfum',
      inciName: 'Parfum',
      turkishName: 'Parfüm',
      aliases: ['Fragrance', 'Aroma'],
      functionTr: 'Koku verici',
      baseSafety: SafetyLevel.caution,
      descriptionTr: 'Hassas ciltlerde iritasyon yapabilir.',
      beneficialFor: [],
      avoidFor: [SkinType.sensitive],
      allergenGroups: ['parfum'],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'shea',
      inciName: 'Butyrospermum Parkii Butter',
      turkishName: 'Shea Yağı',
      aliases: ['Shea Butter'],
      functionTr: 'Nemlendirici',
      baseSafety: SafetyLevel.safe,
      descriptionTr: 'Yoğun yumuşatıcı.',
      beneficialFor: [SkinType.dry],
      avoidFor: [],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'hexanediol',
      inciName: '1,2-Hexanediol',
      turkishName: '1,2-Hekzandiol',
      aliases: [],
      functionTr: 'Nemlendirici',
      baseSafety: SafetyLevel.safe,
      descriptionTr: 'Çözücü ve koruyucu destek.',
      beneficialFor: [],
      avoidFor: [],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
  ];

  group('InciParser', () {
    test('strips English Ingredients header and splits by commas', () {
      final parsed = parser.parse('Ingredients: Aqua, Niacinamide, Parfum.');
      expect(parsed, ['Aqua', 'Niacinamide', 'Parfum']);
    });

    test('strips Turkish İçindekiler header and handles mixed separators', () {
      final parsed = parser.parse(
        'İçindekiler:\n• Aqua;\n• Niacinamide · Parfum | Glycerin',
      );
      expect(parsed, ['Aqua', 'Niacinamide', 'Parfum', 'Glycerin']);
    });

    test('keeps comma inside numeric chemical names like 1,2-Hexanediol', () {
      final parsed = parser.parse('Aqua, 1,2-Hexanediol, Niacinamide');
      expect(parsed, ['Aqua', '1,2-Hexanediol', 'Niacinamide']);
    });

    test('removes duplicates case-insensitively and removes percentages', () {
      final parsed = parser.parse('Niacinamide 10%, niacinamide, Aqua*');
      expect(parsed, ['Niacinamide', 'Aqua']);
    });

    test('matches parenthetical aliases like Aqua (Water) and Parfum (Fragrance)', () {
      final parsed = parser.parse(
        'Aqua (Water), Parfum (Fragrance), Butyrospermum Parkii (Shea) Butter',
      );
      final result = parser.matchIngredients(parsed, sampleDictionary);

      expect(result.matched.map((e) => e.id).toList(), [
        'aqua',
        'parfum',
        'shea',
      ]);
      expect(result.unknown, isEmpty);
    });

    test('normalizes Turkish I/İ/ı characters properly', () {
      expect(parser.normalize('İçindekiler'), 'içindekiler');
      expect(parser.normalize('IŞIK'), 'işik');
      expect(parser.normalize('Vitamin   B3'), 'vitamin b3');
    });

    test(
      'reports unmatched items as unknown without dropping matched ones',
      () {
        final parsed = parser.parse('Aqua, Mystery Extract, Niacinamide');
        final result = parser.matchIngredients(parsed, sampleDictionary);

        expect(result.matched.map((e) => e.id).toList(), [
          'aqua',
          'niacinamide',
        ]);
        expect(result.unknown, ['Mystery Extract']);
      },
    );

    test('handles empty or whitespace-only text', () {
      expect(parser.parse('   \n  '), isEmpty);
    });

    test('caps excessively long INCI text and ingredient counts safely', () {
      final items = List<String>.generate(
        220,
        (i) => 'SyntheticIngredientName${i}_${'X' * 40}',
      );
      final hugeText = items.join(', ');
      expect(hugeText.length, greaterThan(10000));

      final detailed = parser.parseDetailed(hugeText);
      expect(detailed.wasTruncated, isTrue);
      expect(detailed.wasTextTruncated, isTrue);
      expect(
        detailed.ingredients.length,
        lessThanOrEqualTo(InciParser.maxIngredientCount),
      );

      final shortMany = List<String>.generate(200, (i) => 'Ing$i').join(', ');
      expect(shortMany.length, lessThan(InciParser.maxRawTextLength));
      final capped = parser.parseDetailed(shortMany);
      expect(capped.wasTextTruncated, isFalse);
      expect(capped.wasItemCountCapped, isTrue);
      expect(capped.ingredients.length, InciParser.maxIngredientCount);
      expect(parser.parse(shortMany).length, InciParser.maxIngredientCount);
    });

    test('memoizes dictionary index for repeated calls with same list', () {
      final first = parser.buildDictionaryIndex(sampleDictionary);
      final second = parser.buildDictionaryIndex(sampleDictionary);
      expect(identical(first, second), isTrue);

      final matched = parser.matchIngredients(
        const ['Aqua', 'Mystery', 'Parfum'],
        sampleDictionary,
        index: first,
      );
      expect(matched.matchedPositions, {'aqua': 0, 'parfum': 2});
    });
  });
}
