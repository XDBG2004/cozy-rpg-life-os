import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/theme/rpg_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/pixel_button.dart';
import '../../../core/widgets/pixel_card.dart';
import '../../../core/widgets/pixel_sprites.dart';

/// Cozy Pixel RPG "Tavern Gate" authentication screen.
///
/// Supports Email/Password (all platforms), Google Sign-In (Android & Web),
/// and 1-tap Local Demo Mode so the app is immediately explorable before
/// Firebase credentials are linked.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmailAuth() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final notifier = ref.read(authControllerProvider.notifier);
    if (_isRegisterMode) {
      await notifier.registerWithEmail(
        displayName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      await notifier.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final authState = ref.watch(authControllerProvider);
    final bootstrap = ref.watch(firebaseBootstrapProvider);
    final isDark = context.isTavernNight;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.spaceLg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar: Brand & Day/Night Switch
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spaceMd,
                          vertical: AppConstants.spaceXs,
                        ),
                        decoration: BoxDecoration(
                          color: palette.goldSurface,
                          border: Border.all(
                            color: palette.border,
                            width: AppConstants.pixelBorderWidth,
                          ),
                        ),
                        child: Text(
                          'GUILD GATE',
                          style: RpgTheme.pixelDisplay(
                            color: palette.gold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: isDark
                            ? 'Switch to Parchment Day light theme'
                            : 'Switch to Tavern Night dark theme',
                        child: InkWell(
                          onTap: () =>
                              ref.read(themeModeProvider.notifier).toggle(),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppConstants.minTouchTarget,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.spaceMd,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surface,
                              border: Border.all(
                                color: palette.border,
                                width: AppConstants.pixelBorderWidth,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PixelSprite(
                                  isDark
                                      ? PixelSpriteType.sunDay
                                      : PixelSpriteType.moonNight,
                                  size: AppConstants.iconMd,
                                ),
                                const SizedBox(width: AppConstants.spaceSm),
                                Text(
                                  isDark ? 'DAY' : 'NIGHT',
                                  style: RpgTheme.pixelDisplay(
                                    color: palette.ink,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceLg),

                  // Hero Tavern Crest Card
                  PixelCard(
                    accentBarColor: palette.goldFill,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: palette.goldSurface,
                                border: Border.all(
                                  color: palette.border,
                                  width: AppConstants.pixelBorderWidth,
                                ),
                              ),
                              child: const PixelSprite(
                                PixelSpriteType.heroKnight,
                                size: 40,
                                semanticLabel: 'Pixel adventurer crest',
                              ),
                            ),
                            const SizedBox(width: AppConstants.spaceLg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'COZY PIXEL LIFE OS',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Track habits, 复盘 reflections, health & XP across mobile and desktop.',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceLg),

                        // Firebase / Demo Status Banner
                        Container(
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          decoration: BoxDecoration(
                            color: palette.surfaceAlt,
                            border: Border.all(
                              color: bootstrap.isConfigured
                                  ? palette.syncOk
                                  : palette.borderSubtle,
                              width: AppConstants.pixelBorderWidth,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              PixelSprite(
                                PixelSpriteType.gemSync,
                                size: AppConstants.iconMd,
                                primaryColor: bootstrap.isConfigured
                                    ? palette.syncOk
                                    : palette.wis,
                              ),
                              const SizedBox(width: AppConstants.spaceSm),
                              Expanded(
                                child: Text(
                                  bootstrap.statusMessage,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: palette.ink),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceLg),

                        // Instant Local Demo CTA (always available)
                        PixelButton(
                          label: 'ENTER GUILD (LOCAL DEMO)',
                          expand: true,
                          leading: const PixelSprite(
                            PixelSpriteType.swordTasks,
                            size: AppConstants.iconMd,
                          ),
                          onPressed: authState.isBusy
                              ? null
                              : () => ref
                                    .read(authControllerProvider.notifier)
                                    .enterDemoMode(
                                      customName: _nameController.text,
                                    ),
                        ),
                        const SizedBox(height: AppConstants.spaceLg),

                        Row(
                          children: [
                            Expanded(
                              child: Divider(color: palette.borderSubtle),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spaceMd,
                              ),
                              child: Text(
                                'OR CLOUD SYNC ACCOUNT',
                                style: RpgTheme.pixelDisplay(
                                  color: palette.inkMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: palette.borderSubtle),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceLg),

                        // Error Banner
                        if (authState.errorMessage != null) ...[
                          Semantics(
                            liveRegion: true,
                            child: Container(
                              padding: const EdgeInsets.all(
                                AppConstants.spaceMd,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surfaceAlt,
                                border: Border.all(
                                  color: palette.danger,
                                  width: AppConstants.pixelBorderWidth,
                                ),
                              ),
                              child: Text(
                                authState.errorMessage!,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: palette.danger,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppConstants.spaceMd),
                        ],

                        // Email / Password Form with AutofillGroup
                        AutofillGroup(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_isRegisterMode) ...[
                                  TextFormField(
                                    controller: _nameController,
                                    autofillHints: const [AutofillHints.name],
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Adventurer Name',
                                      hintText: 'e.g. Maple Knight',
                                    ),
                                    validator: (value) {
                                      if (_isRegisterMode &&
                                          (value == null ||
                                              value.trim().isEmpty)) {
                                        return 'Enter a display name for your HUD.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppConstants.spaceMd),
                                ],
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Email Address',
                                    hintText: 'you@example.com',
                                  ),
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.isEmpty ||
                                        !trimmed.contains('@')) {
                                      return 'Enter a valid email address.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: AppConstants.spaceMd),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  autofillHints: _isRegisterMode
                                      ? const [AutofillHints.newPassword]
                                      : const [AutofillHints.password],
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submitEmailAuth(),
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    suffixIcon: Semantics(
                                      button: true,
                                      label: _obscurePassword
                                          ? 'Show password'
                                          : 'Hide password',
                                      child: IconButton(
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: palette.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.length < 6) {
                                      return 'Password must be at least 6 characters.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: AppConstants.spaceLg),
                                PixelButton(
                                  label: _isRegisterMode
                                      ? 'CREATE CLOUD ACCOUNT'
                                      : 'SIGN IN WITH EMAIL',
                                  variant: PixelButtonVariant.secondary,
                                  expand: true,
                                  isLoading: authState.isBusy,
                                  onPressed: authState.isBusy
                                      ? null
                                      : _submitEmailAuth,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceMd),

                        // Google Sign-In
                        PixelButton(
                          label: 'CONTINUE WITH GOOGLE',
                          variant: PixelButtonVariant.ghost,
                          expand: true,
                          onPressed: authState.isBusy
                              ? null
                              : () => ref
                                    .read(authControllerProvider.notifier)
                                    .signInWithGoogle(),
                        ),
                        const SizedBox(height: AppConstants.spaceMd),

                        Center(
                          child: TextButton(
                            onPressed: authState.isBusy
                                ? null
                                : () {
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .clearError();
                                    setState(
                                      () => _isRegisterMode = !_isRegisterMode,
                                    );
                                  },
                            child: Text(
                              _isRegisterMode
                                  ? 'Already have a guild account? Sign in'
                                  : 'New adventurer? Register with Email',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: palette.gold,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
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
