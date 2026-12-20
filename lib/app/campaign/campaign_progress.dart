import 'dart:convert';

import 'campaign_data.dart';

/// The player's campaign save. Pure data + JSON; stored on the device.
class CampaignProgress {
  CampaignProgress({
    this.chapter = 0,
    this.node = 0,
    List<String>? jokers,
    this.equipped,
    Set<String>? seenStories,
  })  : jokers = jokers ?? [],
        seenStories = seenStories ?? {};

  /// Current chapter index (== number of healed guardians).
  int chapter;

  /// Current node inside [chapter] (0..[bossNode]).
  int node;

  /// Jokers earned (power ids, see [buildJoker]).
  final List<String> jokers;

  /// The joker active in campaign matches, if any.
  String? equipped;

  /// Story beats already shown (so each plays once).
  final Set<String> seenStories;

  bool get completed => chapter >= campaignChapters.length;

  /// Guardians healed so far.
  int get healedCount => chapter.clamp(0, campaignChapters.length);

  Chapter? get currentChapter => completed ? null : campaignChapters[chapter];

  bool get atBoss => !completed && node == bossNode;

  /// Records a won battle on the current node. Losing changes nothing (linear:
  /// the player stays on the node).
  void winNode() {
    if (completed) return;
    node++;
    if (node >= nodesPerChapter) {
      node = 0;
      chapter++;
    }
  }

  void addJoker(String id) {
    if (!jokers.contains(id)) jokers.add(id);
    equipped ??= id;
  }

  Map<String, dynamic> toJson() => {
        'chapter': chapter,
        'node': node,
        'jokers': jokers,
        'equipped': equipped,
        'seen': seenStories.toList(),
      };

  String encode() => jsonEncode(toJson());

  /// Parses a save. Anything malformed falls back to a fresh campaign.
  static CampaignProgress decode(String? raw) {
    if (raw == null) return CampaignProgress();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final p = CampaignProgress(
        chapter: (j['chapter'] as num).toInt(),
        node: (j['node'] as num).toInt(),
        jokers: [for (final e in j['jokers'] as List) e as String],
        equipped: j['equipped'] as String?,
        seenStories: {for (final e in j['seen'] as List) e as String},
      );
      if (p.chapter < 0 ||
          p.chapter > campaignChapters.length ||
          p.node < 0 ||
          p.node >= nodesPerChapter) {
        return CampaignProgress();
      }
      return p;
    } catch (_) {
      return CampaignProgress();
    }
  }
}
