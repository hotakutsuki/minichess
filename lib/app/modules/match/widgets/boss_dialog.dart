import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../campaign/campaign_data.dart';
import '../../campaign/widgets/campaign_widgets.dart';
import '../../language/controllers/language_controller.dart';
import 'confetti_burst.dart';

/// One line a guardian says over the board (format B of the campaign).
class DialogueLine {
  const DialogueLine({
    required this.chapter,
    required this.text,
    this.sick = true,
    this.banner,
    this.celebrate = false,
    this.voice,
  });

  final Chapter chapter;

  /// Narration clip id (`<chapter>_<line>`), see [playCampaignVoice].
  final String? voice;

  /// Already-translated text.
  final String text;

  /// Sick (boss) or healed portrait.
  final bool sick;

  /// Big headline above the panel, e.g. "Taruka invoca: Marchitar".
  final String? banner;

  /// Confetti behind the panel (the healing).
  final bool celebrate;
}

/// Full-screen dialogue overlay: dims the board, shows the guardian's portrait,
/// name and line; any tap continues.
class BossDialog extends StatelessWidget {
  const BossDialog({super.key, required this.line, required this.onContinue});

  final DialogueLine line;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l = Get.find<LanguageController>();
    final color = Color(line.chapter.color);
    return GestureDetector(
      onTap: onContinue,
      child: Container(
        color: Colors.black.withOpacity(0.55),
        child: Stack(children: [
          if (line.celebrate) const Positioned.fill(child: ConfettiBurst()),
          if (line.banner != null)
            Align(
              alignment: const Alignment(0, -0.55),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.elasticOut,
                builder: (_, s, child) => Transform.scale(scale: s, child: child),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: line.sick ? const Color(0xEE2A1E1E) : color.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: line.sick ? Colors.redAccent : Colors.white, width: 2),
                  ),
                  child: Text(line.banner!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xF0181622),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: color, width: 2),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  SizedBox(
                    width: 88,
                    height: 88,
                    child: ClipOval(
                        child: GuardianPortrait(chapter: line.chapter, sick: line.sick)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.g(line.chapter.key('name')),
                            style: TextStyle(
                                color: Color.lerp(color, Colors.white, 0.4),
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(line.text,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16, height: 1.3)),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(l.g('CampTapToContinue'),
                              style: const TextStyle(
                                  color: Colors.white38, fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// After healing a guardian: pick one of its powers as a joker.
class JokerPickDialog extends StatelessWidget {
  const JokerPickDialog({super.key, required this.chapter});

  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    final l = Get.find<LanguageController>();
    final color = Color(chapter.color);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xF51E1A2A),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF3D27A), width: 2),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                  width: 90,
                  height: 90,
                  child: ClipOval(child: GuardianPortrait(chapter: chapter, sick: false))),
              const SizedBox(height: 8),
              Text(
                  l.g('CampPickJoker').replaceAll('{g}', l.g(chapter.key('name'))),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              for (final id in chapter.jokerIds)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Get.back(result: id),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: color),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.auto_awesome,
                                color: Color(0xFFF3D27A), size: 18),
                            const SizedBox(width: 6),
                            Text(l.g('camp_joker_$id'),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                          ]),
                          const SizedBox(height: 4),
                          Text(l.g('camp_joker_${id}_desc'),
                              style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Small header during a boss battle: the guardian and its remaining lives.
class BossLivesBar extends StatelessWidget {
  const BossLivesBar({super.key, required this.chapter, required this.life});

  final Chapter chapter;

  /// Current life, 0-based.
  final int life;

  @override
  Widget build(BuildContext context) {
    final l = Get.find<LanguageController>();
    final total = chapter.lives.length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xAA1B1B2A),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
        border: Border.all(color: Color(chapter.color)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
            width: 22,
            height: 22,
            child: ClipOval(child: GuardianPortrait(chapter: chapter, sick: true))),
        const SizedBox(width: 6),
        Text(l.g(chapter.key('name')),
            style: const TextStyle(color: Colors.white, fontSize: 13)),
        const SizedBox(width: 8),
        for (var i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: Icon(Icons.favorite,
                size: 14,
                color: i < total - life ? Colors.redAccent : Colors.white24),
          ),
      ]),
    );
  }
}
