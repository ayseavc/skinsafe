import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/services/inci_parser.dart';
import '../../domain/services/skin_analysis_engine.dart';
import 'ingredient_repository.dart';
import 'product_repository.dart';
import 'profile_repository.dart';
import 'scan_history_repository.dart';
import 'tracked_product_repository.dart';

final inciParserProvider = Provider<InciParser>((ref) => const InciParser());

final skinAnalysisEngineProvider = Provider<SkinAnalysisEngine>(
  (ref) => SkinAnalysisEngine(parser: ref.watch(inciParserProvider)),
);

final ingredientRepositoryProvider = Provider<IngredientRepository>(
  (ref) => IngredientRepository(parser: ref.watch(inciParserProvider)),
);

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(parser: ref.watch(inciParserProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => const ProfileRepository(),
);

final trackedProductRepositoryProvider = Provider<TrackedProductRepository>(
  (ref) => const TrackedProductRepository(),
);

final scanHistoryRepositoryProvider = Provider<ScanHistoryRepository>(
  (ref) => const ScanHistoryRepository(),
);
