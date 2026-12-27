import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import 'app_shell.dart';

/// SkinSafe kök widget'ı.
class SkinSafeApp extends StatelessWidget {
  const SkinSafeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: SkinSafeTheme.lightTheme,
      home: const AppShell(),
    );
  }
}
