import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../campaign/campaign_data.dart';
import '../../../data/enums.dart';
import '../../../utils/utils.dart';
import '../../home/controllers/home_controller.dart';
import '../../language/controllers/language_controller.dart';
import '../widgets/campaign_widgets.dart';

/// Plays `assets/sounds/<lang>/campaign/<id>.mp3` (if sound is on), like the
/// intro tale's narration.
void playCampaignVoice(AudioPlayer player, String id) {
  player.stop();
  final sound = Get.isRegistered<HomeController>() &&
      Get.find<HomeController>().withSound.value;
  if (!sound) return;
  final name = Get.find<LanguageController>().language.value?.name;
  final lang = name == languages.es.name
      ? 'es'
      : name == languages.ki.name
          ? 'ki'
          : 'en';
  player.play(AssetSource('sounds/$lang/campaign/$id.mp3'));
}

/// One storybook page: an illustration (optional art) and a verse.
class StoryPage {
  const StoryPage({required this.id, required this.textKey, required this.chapter});

  /// Art file id: `assets/images/campaign/story_<id>.jpg`.
  final String id;
  final String textKey;

  /// Chapter whose colour/guardian the fallback illustration uses.
  final Chapter chapter;
}

/// Storybook pages (format D), like the intro tale: art + rhyming text.
/// Pops when the last page is passed (or skipped).
class StoryView extends StatefulWidget {
  const StoryView({super.key});

  @override
  State<StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<StoryView> {
  late final List<StoryPage> pages = Get.arguments as List<StoryPage>;
  int index = 0;
  final _voice = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _narrate();
  }

  @override
  void dispose() {
    _voice.dispose();
    super.dispose();
  }

  void _narrate() {
    _voice.stop();
    playCampaignVoice(_voice, pages[index].id);
  }

  void _next() {
    playButtonSound();
    if (index >= pages.length - 1) {
      Get.back();
    } else {
      setState(() => index++);
      _narrate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = Get.find<LanguageController>();
    final page = pages[index];
    final color = Color(page.chapter.color);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTap: _next,
          child: Stack(children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 600),
                child: Image.asset(
                  'assets/images/campaign/story_${page.id}.jpg',
                  key: ValueKey(page.id),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _FallbackArt(page: page),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: Container(
                    key: ValueKey(page.textKey),
                    margin: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                    decoration: BoxDecoration(
                      color: const Color(0xE6120F18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: color.withOpacity(0.8)),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(l.g(page.textKey),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.45,
                              fontStyle: FontStyle.italic)),
                      const SizedBox(height: 8),
                      Row(children: [
                        for (var i = 0; i < pages.length; i++)
                          Container(
                            margin: const EdgeInsets.only(right: 4),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == index ? color : Colors.white24),
                          ),
                        const Spacer(),
                        Text(l.g('CampTapToContinue'),
                            style: const TextStyle(color: Colors.white38, fontSize: 11)),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: TextButton(
                onPressed: Get.back,
                child: Text(l.g('CampSkip'),
                    style: const TextStyle(color: Colors.white70)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// No art yet: the realm's colours and mountains, with the guardian (or the
/// dimming sun) in the sky.
class _FallbackArt extends StatelessWidget {
  const _FallbackArt({required this.page});

  final StoryPage page;

  @override
  Widget build(BuildContext context) {
    final ch = page.chapter;
    final healed = page.id.endsWith('_out') || page.id.startsWith('end');
    return Stack(fit: StackFit.expand, children: [
      RealmBackground(chapter: ch, healed: healed),
      Align(
        alignment: const Alignment(0, -0.45),
        child: SizedBox(
          width: 150,
          height: 150,
          child: ch.id == 'inti' || page.id == 'call'
              ? IntiSun(
                  healedCount: page.id.startsWith('end') ? 0 : 3, size: 150)
              : ClipOval(child: GuardianPortrait(chapter: ch, sick: !healed)),
        ),
      ),
    ]);
  }
}
