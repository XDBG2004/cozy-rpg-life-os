import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/rpg_theme.dart';
import '../../../core/widgets/pixel_button.dart';
import '../../../core/widgets/pixel_card.dart';
import '../../../core/widgets/pixel_sprites.dart';

/// Reserved module for Phase 2 (Client-side E2EE Password Book).
class VaultPlaceholderScreen extends StatelessWidget {
  const VaultPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: const Text('GUILD VAULT'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/status'),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: PixelCard(
              accentBarColor: palette.goldFill,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const PixelSprite(PixelSpriteType.vaultLock, size: 32),
                      const SizedBox(width: AppConstants.spaceMd),
                      Expanded(
                        child: Text(
                          'PHASE 2 — E2EE PASSWORD BOOK',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  Text(
                    'This chamber is reserved for Phase 2 client-side end-to-end encrypted secrets. Zero plaintext credentials are stored in Firestore.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppConstants.spaceLg),
                  PixelButton(
                    label: 'RETURN TO STATUS',
                    variant: PixelButtonVariant.secondary,
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/status'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
