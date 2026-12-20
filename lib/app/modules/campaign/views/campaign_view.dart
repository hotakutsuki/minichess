import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../campaign/campaign_data.dart';
import '../../../data/enums.dart';
import '../../../utils/gameObjects/BackgroundController.dart';
import '../../../utils/utils.dart';
import '../../language/controllers/language_controller.dart';
import '../controllers/campaign_controller.dart';
import '../widgets/campaign_widgets.dart';

/// The campaign map: the realm, Inti's sun (dimming as guardians heal), the
/// chapter's 5 battles on a winding path, and the chaski's footprints ahead.
class CampaignView extends GetView<CampaignController> {
  const CampaignView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l = Get.find<LanguageController>();
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(alignment: Alignment.center, children: [
          Get.find<BackgroundController>().backGround(context),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Obx(() => _map(context, l)),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: FloatingActionButton(
              heroTag: 'campaignBack',
              mini: true,
              backgroundColor: brackgroundColor,
              onPressed: Get.back,
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: FloatingActionButton(
              heroTag: 'campaignPrologue',
              mini: true,
              backgroundColor: brackgroundColor,
              onPressed: controller.replayPrologue,
              child: const Icon(Icons.movie_creation_outlined,
                  color: Colors.white),
            ),
          ),
          if (kDebugMode)
            Positioned(
              bottom: 70,
              left: 10,
              child: FloatingActionButton(
                heroTag: 'campaignDebugWin',
                mini: true,
                tooltip: 'DEBUG: ganar este nodo',
                backgroundColor: Colors.redAccent,
                onPressed: controller.debugWin,
                child: const Icon(Icons.skip_next, color: Colors.white),
              ),
            ),
          Obx(() => CampaignCurtain(down: controller.isLoading.value)),
        ]),
      ),
    );
  }

  Widget _map(BuildContext context, LanguageController l) {
    final p = controller.p;
    final ch = controller.shownChapter;
    final idx = controller.viewChapter.value;
    final healed = controller.shownHealed;
    final current = idx == p.chapter && !p.completed;
    final color = Color(ch.color);
    return Column(children: [
      const SizedBox(height: 8),
      // Inti dims with every healed guardian — until the finale restores him.
      IntiSun(healedCount: p.completed ? 0 : p.healedCount, size: 84),
      const SizedBox(height: 4),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
          onPressed: idx > 0 ? () => controller.showChapter(-1) : null,
          icon: const Icon(Icons.chevron_left, color: Colors.white70),
        ),
        Expanded(
          child: Column(children: [
            Text('${l.g('CampChapter')} ${idx + 1}',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            Text(l.g(ch.key('realm')),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
          ]),
        ),
        IconButton(
          onPressed: idx < controller.lastViewable
              ? () => controller.showChapter(1)
              : null,
          icon: const Icon(Icons.chevron_right, color: Colors.white70),
        ),
      ]),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: LayoutBuilder(builder: (context, box) {
              final points = nodePositions(box.biggest, nodesPerChapter);
              final node = current ? p.node : (healed ? nodesPerChapter : 0);
              return Stack(children: [
                Positioned.fill(
                    child: RealmBackground(chapter: ch, healed: healed)),
                Positioned.fill(
                    child: CustomPaint(
                        painter: PathPainter(points: points, done: node))),
                if (current && p.node < nodesPerChapter - 1)
                  ...footprintsBetween(points[p.node], points[p.node + 1], p.node),
                for (var i = 0; i < nodesPerChapter; i++)
                  Positioned(
                    left: points[i].dx - (i == bossNode ? 38 : 28),
                    top: points[i].dy - (i == bossNode ? 38 : 28),
                    child: MapNode(
                      index: i,
                      chapter: ch,
                      state: i < node
                          ? NodeState.done
                          : (i == node && current
                              ? NodeState.current
                              : NodeState.locked),
                      healed: healed,
                      onTap: i == node && current ? controller.startNode : null,
                    ),
                  ),
              ]);
            }),
          ),
        ),
      ),
      _footer(l, color),
    ]);
  }

  Widget _footer(LanguageController l, Color color) {
    final p = controller.p;
    String status;
    if (p.completed) {
      status = l.g('CampCompleted');
    } else if (controller.viewChapter.value < p.chapter) {
      status = l.g(controller.shownChapter.key('healedLine'));
    } else if (p.atBoss) {
      status = l.g('CampBossAwaits')
          .replaceAll('{g}', l.g(controller.shownChapter.key('name')));
    } else {
      status = l
          .g('CampBattleOf')
          .replaceAll('{n}', '${p.node + 1}')
          .replaceAll('{t}', '${nodesPerChapter - 1}');
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(children: [
        Expanded(
          child: Text(status,
              style: const TextStyle(color: Colors.white, fontSize: 14)),
        ),
        const SizedBox(width: 8),
        JokerChip(
          equipped: p.equipped,
          owned: p.jokers,
          onPick: controller.equip,
        ),
      ]),
    );
  }
}

/// Node centres along a winding path, node 0 at the bottom, boss at the top.
List<Offset> nodePositions(Size size, int n) {
  final pts = <Offset>[];
  for (var i = 0; i < n; i++) {
    final t = i / (n - 1);
    final y = size.height * (0.88 - 0.76 * t);
    final x = size.width * (0.5 + 0.28 * sin(i * pi / 1.6 + 0.4));
    pts.add(Offset(i == n - 1 ? size.width / 2 : x, y));
  }
  return pts;
}
