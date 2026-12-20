import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../campaign/campaign_data.dart';
import '../../../campaign/campaign_progress.dart';
import '../../../data/campaign_match_config.dart';
import '../../../data/enums.dart';
import '../../../routes/app_pages.dart';
import '../../home/controllers/home_controller.dart';
import '../views/story_view.dart';

/// Campaign ("El Sol Cansado") map state: the save, which chapter is being
/// viewed, and launching battles.
class CampaignController extends GetxController {
  final progress = CampaignProgress().obs;

  /// Chapter shown on the map (the current one, or a healed one revisited).
  final viewChapter = 0.obs;

  /// Curtain over the map while loading / entering / leaving a battle.
  final isLoading = true.obs;

  CampaignProgress get p => progress.value;

  /// Index of the last chapter the player may look at.
  int get lastViewable => p.chapter.clamp(0, campaignChapters.length - 1);

  Chapter get shownChapter => campaignChapters[viewChapter.value];

  /// Whether the shown chapter's guardian is already healed.
  bool get shownHealed => viewChapter.value < p.chapter;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    progress.value =
        CampaignProgress.decode(prefs.getString(sharedPrefs.campaignProgress.name));
    viewChapter.value = lastViewable;
    await Future.delayed(const Duration(milliseconds: 400));
    isLoading.value = false;
    await playPendingStories();
  }

  /// Plays the story beats the player hasn't seen yet, in order: the call
  /// (after the prologue), the healed realm's closing, then the next realm's
  /// opening — or the finale once Inti is healed. Each plays once.
  Future<void> playPendingStories() async {
    final pages = <StoryPage>[];
    void beat(String id, String textKey, Chapter ch) {
      if (p.seenStories.contains(id)) return;
      p.seenStories.add(id);
      pages.add(StoryPage(id: id, textKey: textKey, chapter: ch));
    }

    final inti = campaignChapters.last;
    beat('call', 'camp_story_call', inti);
    if (p.chapter > 0 && p.chapter <= 4) {
      final prev = campaignChapters[p.chapter - 1];
      beat('${prev.id}_out', prev.key('story_out'), prev);
    }
    if (p.completed) {
      beat('end1', 'camp_story_end1', inti);
      beat('end2', 'camp_story_end2', inti);
      beat('end3', 'camp_story_end3', inti);
    } else {
      final cur = campaignChapters[p.chapter];
      beat('${cur.id}_in', cur.key('story_in'), cur);
    }
    if (pages.isEmpty) return;
    await save();
    await Get.toNamed(Routes.CAMPAIGN_STORY, arguments: pages);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(sharedPrefs.campaignProgress.name, p.encode());
  }

  void showChapter(int delta) {
    final next = viewChapter.value + delta;
    if (next < 0 || next > lastViewable) return;
    viewChapter.value = next;
  }

  /// Plays the current node's battle.
  Future<void> startNode() async {
    if (p.completed) return;
    isLoading.value = true;
    await Future.delayed(const Duration(milliseconds: 500));
    await Get.toNamed(Routes.MATCH,
        arguments: CampaignMatchConfig(
            chapter: p.chapter, node: p.node, joker: p.equipped));
    progress.refresh();
    viewChapter.value = lastViewable;
    await Future.delayed(const Duration(milliseconds: 300));
    isLoading.value = false;
    await playPendingStories();
  }

  /// A campaign battle was won (for a boss: its last life).
  void recordWin() {
    p.winNode();
    progress.refresh();
    save();
  }

  /// Debug-only shortcut (playtesting): win the current node without playing.
  void debugWin() {
    final ch = p.currentChapter;
    final boss = p.atBoss;
    recordWin();
    if (boss && ch != null && !ch.finalBoard && ch.jokerIds.isNotEmpty) {
      addJoker(ch.jokerIds.first);
    }
    if (boss) {
      viewChapter.value = lastViewable;
      playPendingStories();
    }
  }

  void equip(String? id) {
    p.equipped = id;
    progress.refresh();
    save();
  }

  void addJoker(String id) {
    p.addJoker(id);
    progress.refresh();
    save();
  }

  /// Marks a story beat as shown; returns false if it had been shown already.
  bool markSeen(String beat) {
    final added = p.seenStories.add(beat);
    if (added) save();
    return added;
  }

  void replayPrologue() {
    Get.back();
    Get.find<HomeController>().openCampaign(replayPrologue: true);
  }
}
