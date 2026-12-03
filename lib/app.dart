import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/rpg_theme.dart';
import 'core/theme/theme_provider.dart';

/// Root widget wiring Parchment Day / Tavern Night themes and GoRouter.
class CozyRpgLifeOsApp extends ConsumerWidget {
  const CozyRpgLifeOsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Cozy Pixel RPG Life OS',
      debugShowCheckedModeBanner: false,
      theme: RpgTheme.parchmentDay,
      darkTheme: RpgTheme.tavernNight,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
