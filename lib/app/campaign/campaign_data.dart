import '../data/enums.dart';
import '../engine/rule_modifier.dart';

/// Battles per chapter: 4 normal matches, then the guardian boss.
const int nodesPerChapter = 5;

/// Index of the boss node inside a chapter.
const int bossNode = nodesPerChapter - 1;

/// Builds the boss-power modifier [id] targeting [side]. Fresh instance every
/// call: some powers (spawn/wind cadence) keep per-match counters.
RuleModifier buildPower(String id, ModifierSide side) {
  switch (id) {
    case 'spawn':
      return SpawnModifier(piece: chrt.pawn, everyTurns: 2, side: side);
    case 'wither':
      return WitherModifier(turns: 3, side: side);
    case 'wind':
      return WindModifier(everyTurns: 5, side: side);
    case 'return-captured':
      return ReturnCapturedModifier(side: side);
    case 'area-capture':
      return AreaCaptureModifier(side: side);
    case 'double-step':
      return DoubleStepModifier(side: side);
    case 'felled-tiles':
      return FelledTilesModifier(side: side);
    case 'transform-all-osos':
      return TransformAllPiecesModifier(target: chrt.knight, side: side);
  }
  throw ArgumentError('Unknown campaign power: $id');
}

/// The side each power takes when the BOSS uses it (who it helps or hurts).
/// Some powers buff the boss (antagonist), others debuff the player
/// (protagonist). A joker is the same power with the side flipped.
const Map<String, ModifierSide> bossSide = {
  'spawn': ModifierSide.antagonist,
  'wither': ModifierSide.protagonist,
  'wind': ModifierSide.antagonist,
  // The player's captures return to the boss (the condor reclaims its dead).
  'return-captured': ModifierSide.protagonist,
  'area-capture': ModifierSide.antagonist,
  'double-step': ModifierSide.antagonist,
  'felled-tiles': ModifierSide.protagonist,
  'transform-all-osos': ModifierSide.antagonist,
};

ModifierSide _flip(ModifierSide s) => s == ModifierSide.protagonist
    ? ModifierSide.antagonist
    : s == ModifierSide.antagonist
        ? ModifierSide.protagonist
        : s;

/// A joker: a healed guardian's power, turned in the player's favour.
RuleModifier buildJoker(String id) => buildPower(id, _flip(bossSide[id]!));

/// One life of a guardian boss.
class BossLife {
  const BossLife(this.powers, {this.checkmate = false, this.mirror = false});

  /// Power ids active during this life (see [buildPower]).
  final List<String> powers;

  /// Win by checkmate instead of capturing the king (Inti, last life). The
  /// match loop forbids the player's king capture (not the engine: [isInCheck]
  /// must still see the threat for [isCheckmate] to work).
  final bool checkmate;

  /// The boss's pieces are drawn in the player's colours (the reveal).
  final bool mirror;

  List<RuleModifier> buildModifiers() =>
      [for (final id in powers) buildPower(id, bossSide[id]!)];
}

/// A chapter = one realm, its guardian boss and its look.
class Chapter {
  const Chapter({
    required this.id,
    required this.guardian,
    required this.color,
    required this.lives,
    this.finalBoard = false,
  });

  /// Stable id, also the prefix of its text keys (`camp_<id>_*`) and art files.
  final String id;

  /// The guardian's piece (its emblem / fallback portrait).
  final chrt guardian;

  /// Realm colour (ARGB), used for the map and fallbacks.
  final int color;

  final List<BossLife> lives;

  /// Chapter 5 is played on the wider 5×4 board.
  final bool finalBoard;

  /// Jokers offered when this guardian is healed: its own powers.
  List<String> get jokerIds => [
        for (final l in lives)
          for (final p in l.powers) p
      ];

  String key(String suffix) => 'camp_${id}_$suffix';
}

/// The campaign «El Sol Cansado», in order.
const List<Chapter> campaignChapters = [
  Chapter(
    id: 'taruka',
    guardian: chrt.pawn,
    color: 0xFFB0506E,
    lives: [
      BossLife(['spawn']),
      BossLife(['wither']),
    ],
  ),
  Chapter(
    id: 'kuntur',
    guardian: chrt.rock,
    color: 0xFF4F7CA8,
    lives: [
      BossLife(['wind']),
      BossLife(['return-captured']),
    ],
  ),
  Chapter(
    id: 'uturunku',
    guardian: chrt.bishop,
    color: 0xFFC07A45,
    lives: [
      BossLife(['area-capture']),
      BossLife(['double-step']),
    ],
  ),
  Chapter(
    id: 'ukuku',
    guardian: chrt.knight,
    color: 0xFF4E7A45,
    lives: [
      BossLife(['felled-tiles']),
      BossLife(['transform-all-osos']),
    ],
  ),
  Chapter(
    id: 'inti',
    guardian: chrt.king,
    color: 0xFFD4A63A,
    finalBoard: true,
    lives: [
      BossLife([]),
      BossLife(['double-step']),
      BossLife([], checkmate: true, mirror: true),
    ],
  ),
];
