import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_constants.dart';
import '../services/auth_service.dart';
import '../theme/rpg_theme.dart';
import '../theme/theme_provider.dart';
import 'mini_character_hud.dart';
import 'pixel_sprites.dart';
import 'sync_status_gem.dart';

/// Controls whether the PC sidebar (>= 800px) is expanded or collapsed.
class SidebarCollapsedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void setCollapsed(bool value) => state = value;
}

final sidebarCollapsedProvider =
    NotifierProvider<SidebarCollapsedNotifier, bool>(
      SidebarCollapsedNotifier.new,
    );

@immutable
class NavDestinationItem {
  const NavDestinationItem({
    required this.label,
    required this.shortLabel,
    required this.path,
    required this.sprite,
  });

  final String label;
  final String shortLabel;
  final String path;
  final PixelSpriteType sprite;
}

const List<NavDestinationItem> kPrimaryDestinations = [
  NavDestinationItem(
    label: 'Status',
    shortLabel: 'Status',
    path: '/status',
    sprite: PixelSpriteType.shieldStatus,
  ),
  NavDestinationItem(
    label: 'Tasks & Shop',
    shortLabel: 'Tasks',
    path: '/tasks',
    sprite: PixelSpriteType.swordTasks,
  ),
  NavDestinationItem(
    label: 'Diary & 复盘',
    shortLabel: 'Diary',
    path: '/diary',
    sprite: PixelSpriteType.bookDiary,
  ),
  NavDestinationItem(
    label: 'Health',
    shortLabel: 'Health',
    path: '/health',
    sprite: PixelSpriteType.potionHealth,
  ),
  NavDestinationItem(
    label: 'Calendar',
    shortLabel: 'Cal',
    path: '/calendar',
    sprite: PixelSpriteType.calendarChronicle,
  ),
];

/// Responsive Cozy Pixel RPG App Shell:
/// - Mobile (`< 800px`): Compact RPG header + pixel Bottom Navigation Bar.
/// - PC / Desktop (`>= 800px`): Collapsible left sidebar with persistent Mini
///   Character Status HUD + top status bar with Sync Status Gem.
class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onSelectBranch(BuildContext context, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = navigationShell.currentIndex;
    final activeDest = kPrimaryDestinations[
        currentIndex.clamp(0, kPrimaryDestinations.length - 1)];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= AppConstants.desktopBreakpoint;
        if (isDesktop) {
          return _DesktopShell(
            activeDestination: activeDest,
            currentIndex: currentIndex,
            onSelectBranch: (idx) => _onSelectBranch(context, idx),
            child: navigationShell,
          );
        }
        return _MobileShell(
          activeDestination: activeDest,
          currentIndex: currentIndex,
          isVeryNarrow: constraints.maxWidth < 400,
          onSelectBranch: (idx) => _onSelectBranch(context, idx),
          child: navigationShell,
        );
      },
    );
  }
}

class _DesktopShell extends ConsumerWidget {
  const _DesktopShell({
    required this.activeDestination,
    required this.currentIndex,
    required this.onSelectBranch,
    required this.child,
  });

  final NavDestinationItem activeDestination;
  final int currentIndex;
  final ValueChanged<int> onSelectBranch;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.rpg;
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final isDark = context.isTavernNight;
    final reduceMotion = context.reduceMotion;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppConstants.panelDuration,
            curve: Curves.easeOutCubic,
            width: collapsed
                ? AppConstants.sidebarCollapsedWidth
                : AppConstants.sidebarExpandedWidth,
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              border: Border(
                right: BorderSide(
                  color: palette.border,
                  width: AppConstants.pixelBorderWidth,
                ),
              ),
            ),
            child: SafeArea(
              right: false,
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand + Collapse Toggle Row
                    Row(
                      mainAxisAlignment: collapsed
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.spaceBetween,
                      children: [
                        if (!collapsed)
                          Expanded(
                            child: Text(
                              'LIFE OS',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: RpgTheme.pixelDisplay(
                                color: palette.gold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        _HeaderIconButton(
                          tooltip: collapsed
                              ? 'Expand sidebar'
                              : 'Collapse sidebar',
                          semanticLabel: collapsed
                              ? 'Expand navigation sidebar'
                              : 'Collapse navigation sidebar',
                          onTap: () =>
                              ref.read(sidebarCollapsedProvider.notifier).toggle(),
                          child: PixelSprite(
                            collapsed
                                ? PixelSpriteType.expandRight
                                : PixelSpriteType.collapseLeft,
                            size: AppConstants.iconMd,
                            primaryColor: palette.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    // Persistent Mini Character HUD
                    MiniCharacterHud(
                      collapsed: collapsed,
                      onTap: () => onSelectBranch(0),
                    ),
                    const SizedBox(height: AppConstants.spaceLg),
                    // Primary Destinations
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          for (var i = 0; i < kPrimaryDestinations.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppConstants.spaceSm,
                              ),
                              child: _SidebarNavItem(
                                item: kPrimaryDestinations[i],
                                selected: currentIndex == i,
                                collapsed: collapsed,
                                onTap: () => onSelectBranch(i),
                              ),
                            ),
                          Divider(
                            color: palette.borderSubtle,
                            height: AppConstants.spaceLg,
                          ),
                          _SidebarNavItem(
                            item: const NavDestinationItem(
                              label: 'Vault (Phase 2)',
                              shortLabel: 'Vault',
                              path: '/vault',
                              sprite: PixelSpriteType.vaultLock,
                            ),
                            selected:
                                GoRouterState.of(context).matchedLocation ==
                                '/vault',
                            collapsed: collapsed,
                            onTap: () => context.push('/vault'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    // Theme Toggle & Sign Out
                    _SidebarActionRow(
                      collapsed: collapsed,
                      label: isDark ? 'Parchment Day' : 'Tavern Night',
                      sprite: isDark
                          ? PixelSpriteType.sunDay
                          : PixelSpriteType.moonNight,
                      onTap: () =>
                          ref.read(themeModeProvider.notifier).toggle(),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    _SidebarActionRow(
                      collapsed: collapsed,
                      label: 'Sign Out',
                      sprite: PixelSpriteType.signOut,
                      onTap: () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Right Main Workspace
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Shell Header with Sync Status Gem
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spaceXl,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    border: Border(
                      bottom: BorderSide(
                        color: palette.border,
                        width: AppConstants.pixelBorderWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      PixelSprite(
                        activeDestination.sprite,
                        size: AppConstants.iconLg,
                      ),
                      const SizedBox(width: AppConstants.spaceMd),
                      Expanded(
                        child: Text(
                          activeDestination.label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RpgTheme.pixelDisplay(
                            color: palette.ink,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SyncStatusGem(),
                    ],
                  ),
                ),
                // Main Content Area
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppConstants.maxContentWidth,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileShell extends ConsumerWidget {
  const _MobileShell({
    required this.activeDestination,
    required this.currentIndex,
    required this.isVeryNarrow,
    required this.onSelectBranch,
    required this.child,
  });

  final NavDestinationItem activeDestination;
  final int currentIndex;
  final bool isVeryNarrow;
  final ValueChanged<int> onSelectBranch;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.rpg;
    final isDark = context.isTavernNight;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: Column(
        children: [
          // SafeArea Top RPG Header Bar
          Container(
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(
                bottom: BorderSide(
                  color: palette.border,
                  width: AppConstants.pixelBorderWidth,
                ),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                  vertical: AppConstants.spaceSm,
                ),
                child: Row(
                  children: [
                    PixelSprite(
                      activeDestination.sprite,
                      size: AppConstants.iconLg,
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Text(
                        activeDestination.shortLabel.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: RpgTheme.pixelDisplay(
                          color: palette.ink,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    SyncStatusGem(compact: isVeryNarrow),
                    const SizedBox(width: AppConstants.spaceSm),
                    _HeaderIconButton(
                      tooltip: isDark
                          ? 'Switch to Parchment Day'
                          : 'Switch to Tavern Night',
                      semanticLabel: isDark
                          ? 'Switch to Parchment Day light theme'
                          : 'Switch to Tavern Night dark theme',
                      onTap: () =>
                          ref.read(themeModeProvider.notifier).toggle(),
                      child: PixelSprite(
                        isDark
                            ? PixelSpriteType.sunDay
                            : PixelSpriteType.moonNight,
                        size: AppConstants.iconMd,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceXs),
                    _HeaderIconButton(
                      tooltip: 'Sign out',
                      semanticLabel: 'Sign out of guild account',
                      onTap: () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                      child: PixelSprite(
                        PixelSpriteType.signOut,
                        size: AppConstants.iconMd,
                        primaryColor: palette.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Active Feature Screen
          Expanded(child: child),
        ],
      ),
      // Pixel Bottom Navigation Bar (< 800px)
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(
            top: BorderSide(
              color: palette.border,
              width: AppConstants.pixelBorderWidth,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < kPrimaryDestinations.length; i++)
                  Expanded(
                    child: _BottomNavButton(
                      item: kPrimaryDestinations[i],
                      selected: currentIndex == i,
                      onTap: () => onSelectBranch(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final NavDestinationItem item;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final bg = widget.selected
        ? palette.goldSurface
        : (_hovered ? palette.surface : Colors.transparent);
    final border = _focused
        ? palette.focusRing
        : (widget.selected
            ? palette.border
            : (_hovered ? palette.borderSubtle : Colors.transparent));

    final button = Semantics(
      button: true,
      selected: widget.selected,
      label: widget.item.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppConstants.minTouchTarget,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: widget.collapsed
                  ? AppConstants.spaceXs
                  : AppConstants.spaceMd,
              vertical: AppConstants.spaceSm,
            ),
            decoration: BoxDecoration(
              color: bg,
              border: Border.all(
                color: border,
                width: AppConstants.pixelBorderWidth,
              ),
            ),
            child: Row(
              mainAxisAlignment: widget.collapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                PixelSprite(
                  widget.item.sprite,
                  size: AppConstants.iconMd,
                ),
                if (!widget.collapsed) ...[
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RpgTheme.pixelDisplay(
                        color: widget.selected ? palette.gold : palette.ink,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.collapsed) {
      return Tooltip(message: widget.item.label, child: button);
    }
    return button;
  }
}

class _SidebarActionRow extends StatelessWidget {
  const _SidebarActionRow({
    required this.collapsed,
    required this.label,
    required this.sprite,
    required this.onTap,
  });

  final bool collapsed;
  final String label;
  final PixelSpriteType sprite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final content = Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppConstants.minTouchTarget,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: collapsed ? AppConstants.spaceXs : AppConstants.spaceMd,
            vertical: AppConstants.spaceSm,
          ),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border.all(
              color: palette.borderSubtle,
              width: AppConstants.pixelBorderWidth,
            ),
          ),
          child: Row(
            mainAxisAlignment: collapsed
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              PixelSprite(
                sprite,
                size: AppConstants.iconMd,
                primaryColor: sprite == PixelSpriteType.signOut
                    ? palette.ink
                    : null,
              ),
              if (!collapsed) ...[
                const SizedBox(width: AppConstants.spaceMd),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return collapsed ? Tooltip(message: label, child: content) : content;
  }
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavDestinationItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppConstants.minTouchTarget,
          ),
          decoration: BoxDecoration(
            color: selected ? palette.goldSurface : Colors.transparent,
            border: Border(
              top: BorderSide(
                color: selected ? palette.gold : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PixelSprite(item.sprite, size: AppConstants.iconMd),
              const SizedBox(height: 4),
              Text(
                item.shortLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RpgTheme.pixelDisplay(
                  color: selected ? palette.gold : palette.inkMuted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.semanticLabel,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final String semanticLabel;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: AppConstants.minTouchTarget,
            height: AppConstants.minTouchTarget,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              border: Border.all(
                color: palette.border,
                width: AppConstants.pixelBorderWidth,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
