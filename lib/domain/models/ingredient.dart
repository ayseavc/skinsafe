import 'safety_level.dart';
import 'skin_type.dart';

/// Kozmetik INCI içerik maddesi modeli.
class Ingredient {
  const Ingredient({
    required this.id,
    required this.inciName,
    required this.turkishName,
    required this.aliases,
    required this.functionTr,
    required this.baseSafety,
    required this.descriptionTr,
    required this.beneficialFor,
    required this.avoidFor,
    required this.allergenGroups,
    required this.comedogenicRating,
  });

  final String id;
  final String inciName;
  final String turkishName;
  final List<String> aliases;
  final String functionTr;
  final SafetyLevel baseSafety;
  final String descriptionTr;
  final List<SkinType> beneficialFor;
  final List<SkinType> avoidFor;
  final List<String> allergenGroups;
  final int comedogenicRating;

  Map<String, dynamic> toJson() => {
    'id': id,
    'inciName': inciName,
    'turkishName': turkishName,
    'aliases': aliases,
    'functionTr': functionTr,
    'baseSafety': baseSafety.name,
    'descriptionTr': descriptionTr,
    'beneficialFor': beneficialFor.map((e) => e.name).toList(),
    'avoidFor': avoidFor.map((e) => e.name).toList(),
    'allergenGroups': allergenGroups,
    'comedogenicRating': comedogenicRating,
  };

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    List<String> readStrings(dynamic value) =>
        value is List ? value.map((e) => e.toString()).toList() : <String>[];

    List<SkinType> readSkinTypes(dynamic value) => value is List
        ? value.map((e) => SkinType.fromKey(e.toString())).toList()
        : <SkinType>[];

    return Ingredient(
      id: json['id'] as String,
      inciName: json['inciName'] as String,
      turkishName: json['turkishName'] as String,
      aliases: readStrings(json['aliases']),
      functionTr: json['functionTr'] as String,
      baseSafety: SafetyLevel.fromKey(json['baseSafety'] as String?),
      descriptionTr: json['descriptionTr'] as String,
      beneficialFor: readSkinTypes(json['beneficialFor']),
      avoidFor: readSkinTypes(json['avoidFor']),
      allergenGroups: readStrings(json['allergenGroups']),
      comedogenicRating: (json['comedogenicRating'] as num?)?.toInt() ?? 0,
    );
  }
}
