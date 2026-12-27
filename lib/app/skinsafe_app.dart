import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/profile/application/profile_controller.dart';
import 'app_shell.dart';

/// SkinSafe kök widget'ı.
class SkinSafeApp extends ConsumerWidget {
  const SkinSafeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: SkinSafeTheme.lightTheme,
      home: profileAsync.when(
        loading: () => const Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: CircularProgressIndicator(color: AppColors.primarySage),
          ),
        ),
        error: (_, _) => const AppShell(),
        data: (profile) => profile.onboardingCompleted
            ? const AppShell()
            : const OnboardingScreen(),
      ),
    );
  }
}
