import '../campaign/campaign_data.dart';

/// Match route argument for a campaign battle: a solo match vs the AI on
/// [chapter]/[node], with the player's equipped [joker] (power id) if any.
class CampaignMatchConfig {
  const CampaignMatchConfig(
      {required this.chapter, required this.node, this.joker});

  final int chapter;
  final int node;
  final String? joker;

  Chapter get chapterData => campaignChapters[chapter];
  bool get isBoss => node == bossNode;
}
