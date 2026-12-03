import 'package:material_ui/material_ui.dart';

import '../theme/rpg_palette.dart';
import '../theme/rpg_theme.dart';

/// Hand-crafted pixel-art icon & sprite catalog.
///
/// Replaces all emojis/generic icons with crisp grid-aligned pixel art
/// rendered with anti-aliasing disabled.
enum PixelSpriteType {
  heroKnight,
  heroMage,
  heroRanger,
  heroCat,
  shieldStatus,
  swordTasks,
  bookDiary,
  potionHealth,
  calendarChronicle,
  vaultLock,
  coinGold,
  gemSync,
  sunDay,
  moonNight,
  heartVit,
  scrollWis,
  crystalInt,
  axeStr,
  starCustom,
  flameStreak,
  cakeBirthday,
  scaleWeight,
  editQuill,
  plusPixel,
  collapseLeft,
  expandRight,
  signOut,
  cloudDrive,
}

/// Renders a crisp, pixel-grid-aligned sprite with `isAntiAlias = false`.
///
/// By default, icons placed beside visible labels are excluded from the
/// semantics tree (per accessibility best practices). Supply [semanticLabel]
/// when the sprite conveys standalone meaning.
class PixelSprite extends StatelessWidget {
  const PixelSprite(
    this.type, {
    super.key,
    this.size = 24,
    this.primaryColor,
    this.accentColor,
    this.semanticLabel,
  });

  final PixelSpriteType type;
  final double size;
  final Color? primaryColor;
  final Color? accentColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.rpg;
    final paintWidget = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PixelSpritePainter(
          grid: _spriteGrids[type]!,
          colorMap: _buildColorMap(
            type: type,
            palette: palette,
            primaryOverride: primaryColor,
            accentOverride: accentColor,
          ),
        ),
      ),
    );

    if (semanticLabel != null) {
      return Semantics(
        label: semanticLabel,
        image: true,
        child: paintWidget,
      );
    }
    return ExcludeSemantics(child: paintWidget);
  }
}

/// Wrapper for raster pixel-art images that enforces `FilterQuality.none`
/// across the entire app (AGENTS.md Section 3).
class PixelImage extends StatelessWidget {
  const PixelImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.semanticLabel,
  });

  final ImageProvider image;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Image(
      image: image,
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.none,
      isAntiAlias: false,
      semanticLabel: semanticLabel,
    );
  }
}

class _PixelSpritePainter extends CustomPainter {
  const _PixelSpritePainter({
    required this.grid,
    required this.colorMap,
  });

  final List<String> grid;
  final Map<String, Color> colorMap;

  @override
  void paint(Canvas canvas, Size size) {
    if (grid.isEmpty) return;
    final rows = grid.length;
    final cols = grid.first.length;
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var y = 0; y < rows; y++) {
      final row = grid[y];
      for (var x = 0; x < row.length; x++) {
        final key = row[x];
        if (key == '.' || key == ' ') continue;
        final color = colorMap[key];
        if (color == null) continue;
        paint.color = color;
        // Slight overlap (0.2px) avoids hairline subpixel seams on fractional DPR.
        canvas.drawRect(
          Rect.fromLTWH(
            x * cellW,
            y * cellH,
            cellW + 0.2,
            cellH + 0.2,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelSpritePainter oldDelegate) {
    return oldDelegate.grid != grid || !mapEquals(oldDelegate.colorMap, colorMap);
  }
}

bool mapEquals(Map<String, Color> a, Map<String, Color> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}

Map<String, Color> _buildColorMap({
  required PixelSpriteType type,
  required RpgPalette palette,
  Color? primaryOverride,
  Color? accentOverride,
}) {
  final outline = palette.border;
  final primary = primaryOverride ?? palette.gold;
  final accent = accentOverride ?? palette.goldFill;
  final highlight = palette.surfaceHighlight;

  return switch (type) {
    PixelSpriteType.heroKnight => {
      'O': outline,
      'H': palette.str, // Plume / scarf
      'A': const Color(0xFFB7C4CE), // Helm steel
      'L': highlight, // Steel gleam
      'S': const Color(0xFFEBC5A1), // Skin
      'E': palette.ink, // Eyes
      'T': palette.vit, // Tunic
      'G': palette.goldFill, // Belt buckle
    },
    PixelSpriteType.heroMage => {
      'O': outline,
      'C': palette.wis, // Scholar hat & robe (teal)
      'G': palette.goldFill, // Hat band & star clasp
      'S': const Color(0xFFEBC5A1), // Skin
      'E': palette.ink, // Eyes
      'L': highlight,
    },
    PixelSpriteType.heroRanger => {
      'O': outline,
      'H': palette.vit, // Forest hood & cloak
      'L': palette.goldFill, // Clasp & trim
      'S': const Color(0xFFEBC5A1), // Skin
      'E': palette.ink, // Eyes
      'B': const Color(0xFF7B5436), // Leather tunic
    },
    PixelSpriteType.heroCat => {
      'O': outline,
      'F': const Color(0xFFD98B3A), // Ginger fur
      'L': const Color(0xFFF6DFB8), // Belly & muzzle
      'E': palette.ink, // Eyes
      'S': palette.str, // Cozy scarf
      'G': palette.goldFill, // Bell
    },
    PixelSpriteType.shieldStatus => {
      'O': outline,
      'P': primaryOverride ?? palette.intStat,
      'A': accentOverride ?? palette.goldFill,
      'L': highlight,
    },
    PixelSpriteType.swordTasks => {
      'O': outline,
      'B': primaryOverride ?? const Color(0xFF9EB0BD),
      'L': highlight,
      'G': accentOverride ?? palette.goldFill,
      'H': palette.str,
    },
    PixelSpriteType.bookDiary => {
      'O': outline,
      'C': primaryOverride ?? palette.wis,
      'P': palette.surface,
      'G': accentOverride ?? palette.goldFill,
    },
    PixelSpriteType.potionHealth => {
      'O': outline,
      'K': palette.border,
      'G': palette.surfaceHighlight,
      'L': primaryOverride ?? palette.vit,
      'A': accentOverride ?? palette.goldFill,
    },
    PixelSpriteType.calendarChronicle => {
      'O': outline,
      'H': primaryOverride ?? palette.str,
      'P': palette.surface,
      'D': accentOverride ?? palette.gold,
    },
    PixelSpriteType.vaultLock => {
      'O': outline,
      'M': primaryOverride ?? palette.inkMuted,
      'G': accentOverride ?? palette.goldFill,
      'K': palette.ink,
    },
    PixelSpriteType.coinGold => {
      'O': outline,
      'G': primaryOverride ?? palette.goldFill,
      'D': palette.gold,
      'L': highlight,
    },
    PixelSpriteType.gemSync => {
      'O': outline,
      'P': primary,
      'L': highlight,
      'D': accent,
    },
    PixelSpriteType.sunDay => {
      'G': primaryOverride ?? palette.goldFill,
      'D': palette.gold,
      'L': highlight,
    },
    PixelSpriteType.moonNight => {
      'G': primaryOverride ?? palette.goldFill,
      'L': highlight,
      'S': palette.intStat,
    },
    PixelSpriteType.heartVit => {
      'O': outline,
      'P': primaryOverride ?? palette.vit,
      'L': highlight,
    },
    PixelSpriteType.scrollWis => {
      'O': outline,
      'P': palette.surface,
      'T': primaryOverride ?? palette.wis,
      'G': palette.goldFill,
    },
    PixelSpriteType.crystalInt => {
      'O': outline,
      'P': primaryOverride ?? palette.intStat,
      'L': highlight,
    },
    PixelSpriteType.axeStr => {
      'O': outline,
      'P': primaryOverride ?? palette.str,
      'W': palette.border,
      'L': highlight,
    },
    PixelSpriteType.starCustom => {
      'O': outline,
      'P': primaryOverride ?? palette.goldFill,
      'L': highlight,
    },
    PixelSpriteType.flameStreak => {
      'O': palette.str,
      'G': palette.goldFill,
      'L': highlight,
    },
    PixelSpriteType.cakeBirthday => {
      'O': outline,
      'F': palette.goldFill, // Candle flame
      'I': highlight, // Frosting
      'C': palette.str, // Berry layer
      'B': const Color(0xFFD9A76A), // Sponge cake
    },
    PixelSpriteType.scaleWeight => {
      'O': outline,
      'B': primaryOverride ?? palette.vit,
      'P': palette.surface,
      'N': palette.str, // Scale needle
    },
    PixelSpriteType.editQuill => {
      'O': outline,
      'F': primaryOverride ?? palette.goldFill,
      'L': highlight,
    },
    PixelSpriteType.plusPixel ||
    PixelSpriteType.collapseLeft ||
    PixelSpriteType.expandRight ||
    PixelSpriteType.signOut ||
    PixelSpriteType.cloudDrive => {
      'O': primaryOverride ?? palette.ink,
      'A': accentOverride ?? palette.gold,
    },
  };
}

/// Resolves a stored Firestore `avatar_id` string into a crisp pixel sprite.
PixelSpriteType avatarSpriteFromId(String avatarId) {
  return switch (avatarId) {
    'mage' => PixelSpriteType.heroMage,
    'ranger' => PixelSpriteType.heroRanger,
    'cat' => PixelSpriteType.heroCat,
    _ => PixelSpriteType.heroKnight,
  };
}

const Map<PixelSpriteType, List<String>> _spriteGrids = {
  // 12x12 cozy pixel knight adventurer
  PixelSpriteType.heroKnight: [
    '....HHHH....',
    '...OAAAAO...',
    '..OALAAAO...',
    '..OAAAAAAO..',
    '..OSSSSSSO..',
    '..OSEOSEOO..',
    '..OSSSSSSO..',
    '...OHTTTO...',
    '..OHTTTTHO..',
    '..OTTGTTTO..',
    '...OOTTOO...',
    '...OO..OO...',
  ],
  // 12x12 scholar mage (teal pointed hat & lantern clasp)
  PixelSpriteType.heroMage: [
    '.....OO.....',
    '....OCCO....',
    '...OCCCCO...',
    '..OGGGGGGO..',
    '.OCCCCCCCCO.',
    '..OSSSSSSO..',
    '..OSEOSEOO..',
    '...OCCCCO...',
    '..OCCGGCCO..',
    '..OCCCCCCO..',
    '...OCCCCO...',
    '...OO..OO...',
  ],
  // 12x12 woodland ranger (emerald hood & leather tunic)
  PixelSpriteType.heroRanger: [
    '...OOOOOO...',
    '..OHHHHHHO..',
    '.OHHHLLHHHO.',
    '.OHHSSSSHHO.',
    '..OSEOSEOO..',
    '..OHSSSSHO..',
    '...OBLLBO...',
    '..OHBBBBHO..',
    '..OHBBBBHO..',
    '...OBBBBO...',
    '...OO..OO...',
    '............',
  ],
  // 12x12 cozy tavern ginger cat adventurer
  PixelSpriteType.heroCat: [
    '..OO....OO..',
    '.OFFO..OFFO.',
    '.OFFOOOOFFO.',
    '.OFFFFFFFFO.',
    '.OFEFFFFEFO.',
    '.OFFLLLLFFO.',
    '..OFFFFFFO..',
    '..OSSSSSSO..',
    '..OSSGGSSO..',
    '..OFFLLFFO..',
    '...OOFFOO...',
    '...OO..OO...',
  ],
  PixelSpriteType.shieldStatus: [
    '..OOOOOOOO..',
    '.OPPPAPPPPO.',
    '.OPLPAPPPPO.',
    '.OPPPAPPPPO.',
    '.OAAAAAAAAO.',
    '.OPPPAPPPPO.',
    '..OPPAPPPPO.',
    '..OPPAPPPPO.',
    '...OPAPPO...',
    '....OAAO....',
    '.....OO.....',
    '............',
  ],
  PixelSpriteType.swordTasks: [
    '.........OO.',
    '........OBLO',
    '.......OBLO.',
    '......OBLO..',
    '.....OBLO...',
    '..OGOBLO....',
    '...OGGO.....',
    '..OHOOG.....',
    '.OHHO..O....',
    '.OHO........',
    '..O.........',
    '............',
  ],
  PixelSpriteType.bookDiary: [
    '..OOOOOOOO..',
    '.OCCCCCCCCO.',
    '.OCGCCCCCCO.',
    '.OCGCCCCCCO.',
    '.OCGCCCCCCO.',
    '.OCGCCCCCCO.',
    '.OCGCCCCCCO.',
    '.OCGCCCCCCO.',
    '.OCCCCCCCCO.',
    '.OPPPPPPPPO.',
    '..OOOOOOOO..',
    '............',
  ],
  PixelSpriteType.potionHealth: [
    '....OOOO....',
    '....OKKO....',
    '....OOOO....',
    '....OGGO....',
    '...OGGGGO...',
    '..OGLLLLGO..',
    '.OGLLLLLLGO.',
    '.OGLAALLLGO.',
    '.OGLLLLLLGO.',
    '..OGLLLLGO..',
    '...OOOOOO...',
    '............',
  ],
  PixelSpriteType.calendarChronicle: [
    '..O......O..',
    '.OOOOOOOOOO.',
    '.OHHHHHHHHO.',
    '.OHHHHHHHHO.',
    '.OOOOOOOOOO.',
    '.OPPPPPPPPO.',
    '.OPDDPPDDPO.',
    '.OPDDPPDDPO.',
    '.OPPPPPPPPO.',
    '.OPDDPPPPPO.',
    '.OOOOOOOOOO.',
    '............',
  ],
  PixelSpriteType.vaultLock: [
    '....OOOO....',
    '...OMMMMO...',
    '...OM..MO...',
    '...OM..MO...',
    '..OOOOOOOO..',
    '.OGGGGGGGGO.',
    '.OGGGKKGGGO.',
    '.OGGGKKGGGO.',
    '.OGGGGKGGGO.',
    '.OGGGGGGGGO.',
    '..OOOOOOOO..',
    '............',
  ],
  PixelSpriteType.coinGold: [
    '...OOOOOO...',
    '..OGGGGGGO..',
    '.OGLGGGGDGO.',
    '.OGLGDDGGGO.',
    '.OGGGDDGGGO.',
    '.OGGGDDGGGO.',
    '.OGGGDDGGGO.',
    '.OGGGGGGDGO.',
    '..OGDDDDGO..',
    '...OOOOOO...',
    '............',
    '............',
  ],
  PixelSpriteType.gemSync: [
    '.....OO.....',
    '....OPLO....',
    '...OPPLPO...',
    '..OPLPPPDO..',
    '.OPLPPPPPDO.',
    '.OPPPPPPPDO.',
    '..OPPPPPDO..',
    '...OPPPDO...',
    '....OPDO....',
    '.....OO.....',
    '............',
    '............',
  ],
  PixelSpriteType.sunDay: [
    '.....G......',
    '.G...G...G..',
    '..G.GGG.G...',
    '...GLLGG....',
    '.GGGLGGGGGG.',
    '...GGGGDG...',
    '..G.GGD.G...',
    '.G...G...G..',
    '.....G......',
    '............',
    '............',
    '............',
  ],
  PixelSpriteType.moonNight: [
    '....GGG..S..',
    '..GGLGG.....',
    '.GGLG.......',
    '.GLG....S...',
    '.GGG........',
    '.GGG........',
    '.GGGG.......',
    '..GGGGG..S..',
    '...GGGGGG...',
    '.....GGG....',
    '............',
    '............',
  ],
  PixelSpriteType.heartVit: [
    '............',
    '..OOO..OOO..',
    '.OPPPOPPPPO.',
    '.OPLPPPPPPO.',
    '.OPLPPPPPPO.',
    '.OPPPPPPPPO.',
    '..OPPPPPPO..',
    '...OPPPPO...',
    '....OPPO....',
    '.....OO.....',
    '............',
    '............',
  ],
  PixelSpriteType.scrollWis: [
    '..OOOOOOOO..',
    '.OGPPPPPPGO.',
    '.OGPTTTTPGO.',
    '..OPPPPPPO..',
    '..OPTTTTPO..',
    '..OPPPPPPO..',
    '..OPTTTPPO..',
    '..OPPPPPPO..',
    '.OGPPPPPPGO.',
    '..OOOOOOOO..',
    '............',
    '............',
  ],
  PixelSpriteType.crystalInt: [
    '.....OO.....',
    '....OPLO....',
    '...OPLPPO...',
    '...OPLPPO...',
    '..OPLPPPPO..',
    '..OPPPPPPO..',
    '..OPPPPPPO..',
    '...OPPPPO...',
    '....OPPO....',
    '.....OO.....',
    '............',
    '............',
  ],
  PixelSpriteType.axeStr: [
    '....OOOO....',
    '...OPLPPO...',
    '..OPLPPPPO..',
    '..OPPPWPO...',
    '...OOOWO....',
    '.....OWO....',
    '.....OWO....',
    '.....OWO....',
    '.....OWO....',
    '.....OOO....',
    '............',
    '............',
  ],
  PixelSpriteType.flameStreak: [
    '.....O......',
    '....OOO.....',
    '...OOGOO....',
    '..OOGGGOO...',
    '..OGGLGGO...',
    '.OOGLLGGOO..',
    '.OGGLLGGGO..',
    '.OOGGGGGOO..',
    '..OOGGGOO...',
    '...OOOOO....',
    '............',
    '............',
  ],
  PixelSpriteType.starCustom: [
    '.....OO.....',
    '....OPLO....',
    '....OPPP....',
    '.OOOPPPPOOO.',
    'OPLPPPPPPPO.',
    '.OPPPPPPPPO.',
    '..OPPPPPPO..',
    '..OPPPPPPO..',
    '.OPPPOOPPPO.',
    '.OOO....OOO.',
    '............',
    '............',
  ],
  PixelSpriteType.cakeBirthday: [
    '.....FF.....',
    '.....OO.....',
    '.....OO.....',
    '..OOOOOOOO..',
    '.OIIIIIIIIO.',
    '.OICICICICO.',
    '.OBBBBBBBBO.',
    '.OCCCCCCCCO.',
    '.OBBBBBBBBO.',
    '.OOOOOOOOOO.',
    '............',
    '............',
  ],
  PixelSpriteType.scaleWeight: [
    '..OOOOOOOO..',
    '.OBBBBBBBBO.',
    '.OBPPPPPPBO.',
    '.OBPPNNPPBO.',
    '.OBPPPNPPBO.',
    '.OBBBBBBBBO.',
    '.OBBBBBBBBO.',
    '.OBBBBBBBBO.',
    '.OBBBBBBBBO.',
    '..OOOOOOOO..',
    '............',
    '............',
  ],
  PixelSpriteType.editQuill: [
    '........OOO.',
    '.......OFLO.',
    '......OFFLO.',
    '.....OFFFO..',
    '....OFFFO...',
    '...OFFFO....',
    '..OFFOO.....',
    '.OOFO.......',
    '.OOO........',
    '.O..........',
    '............',
    '............',
  ],
  PixelSpriteType.plusPixel: [
    '............',
    '.....OO.....',
    '.....OO.....',
    '.....OO.....',
    '.....OO.....',
    '.OOOOOOOOOO.',
    '.OOOOOOOOOO.',
    '.....OO.....',
    '.....OO.....',
    '.....OO.....',
    '.....OO.....',
    '............',
  ],
  PixelSpriteType.collapseLeft: [
    '............',
    '......OO....',
    '.....OO.....',
    '....OO......',
    '...OO.......',
    '..OO..OOOOO.',
    '...OO.......',
    '....OO......',
    '.....OO.....',
    '......OO....',
    '............',
    '............',
  ],
  PixelSpriteType.expandRight: [
    '............',
    '....OO......',
    '.....OO.....',
    '......OO....',
    '.......OO...',
    '.OOOOO..OO..',
    '.......OO...',
    '......OO....',
    '.....OO.....',
    '....OO......',
    '............',
    '............',
  ],
  PixelSpriteType.signOut: [
    '.OOOOOO.....',
    '.OO....OO...',
    '.OO.....OO..',
    '.OO..OOOOOO.',
    '.OO.....OO..',
    '.OO....OO...',
    '.OO.........',
    '.OOOOOO.....',
    '............',
    '............',
    '............',
    '............',
  ],
  PixelSpriteType.cloudDrive: [
    '............',
    '....OOOO....',
    '...O....O...',
    '..O......OO.',
    '.O.........O',
    '.O..AAAA...O',
    '.O.A....A..O',
    '.OOOOOOOOOOO',
    '............',
    '............',
    '............',
    '............',
  ],
};
