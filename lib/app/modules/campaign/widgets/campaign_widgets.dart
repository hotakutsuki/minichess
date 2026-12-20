import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../campaign/campaign_data.dart';
import '../../../data/enums.dart';
import '../../../utils/utils.dart';
import '../../language/controllers/language_controller.dart';

/// Desaturates (and darkens) a realm while its guardian is still sick.
const ColorFilter sickFilter = ColorFilter.matrix(<double>[
  0.26, 0.55, 0.08, 0, -10, //
  0.24, 0.57, 0.08, 0, -10, //
  0.24, 0.55, 0.10, 0, -10, //
  0, 0, 0, 1, 0,
]);

const ColorFilter _noFilter = ColorFilter.mode(Colors.transparent, BlendMode.dst);

/// Full-screen sun curtain used while entering/leaving battles (same look as
/// Home's loading curtain).
class CampaignCurtain extends StatelessWidget {
  const CampaignCurtain({super.key, required this.down});

  final bool down;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedPositioned(
      top: down ? 10 : -size.height,
      left: 5,
      curve: Curves.easeOutExpo,
      duration: const Duration(milliseconds: 500),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: brackgroundColorSolid,
        ),
        width: size.width - 10,
        height: size.height - 20,
        child: Center(
            child: SizedBox(
                height: 60,
                child: Image.asset('assets/images/pieces/wkingd.png'))),
      ),
    );
  }
}

/// Inti, drawn as the sun piece, eclipsed a little more for every healed
/// guardian — the clue that healing them is not what's dimming him.
class IntiSun extends StatelessWidget {
  const IntiSun({super.key, required this.healedCount, this.size = 80});

  final int healedCount;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dim = (healedCount.clamp(0, 4) * 0.2); // 0 → 0.8
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        Opacity(
          opacity: 1 - dim * 0.7,
          child: Image.asset('assets/images/pieces/wkings.png'),
        ),
        // The eclipse shadow creeping in from the right.
        ClipOval(
          child: SizedBox(
            width: size * 0.62,
            height: size * 0.62,
            child: Stack(children: [
              Positioned(
                left: size * 0.62 * (1 - dim),
                top: 0,
                child: Container(
                  width: size * 0.62,
                  height: size * 0.62,
                  decoration: const BoxDecoration(
                      color: Color(0xDD0A0A14), shape: BoxShape.circle),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// The realm's map art if present, else a gradient with mountain silhouettes.
/// Greyed out until its guardian is healed.
class RealmBackground extends StatelessWidget {
  const RealmBackground({super.key, required this.chapter, required this.healed});

  final Chapter chapter;
  final bool healed;

  @override
  Widget build(BuildContext context) {
    final color = Color(chapter.color);
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(color, Colors.white, 0.35)!,
            color,
            Color.lerp(color, Colors.black, 0.55)!,
          ],
        ),
      ),
      child: CustomPaint(painter: _MountainsPainter(color)),
    );
    return ColorFiltered(
      colorFilter: healed ? _noFilter : sickFilter,
      child: Image.asset(
        'assets/images/campaign/map_${chapter.id}.jpg',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

class _MountainsPainter extends CustomPainter {
  _MountainsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    void ridge(double base, double amp, double phase, Color c) {
      final path = Path()..moveTo(0, s.height);
      for (var x = 0.0; x <= s.width; x += 8) {
        final y = s.height * base -
            amp * s.height * (0.5 + 0.5 * sin(x / s.width * 5 + phase)) -
            amp * s.height * 0.4 * sin(x / s.width * 13 + phase * 2).abs();
        path.lineTo(x, y);
      }
      path
        ..lineTo(s.width, s.height)
        ..close();
      canvas.drawPath(path, Paint()..color = c);
      canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0x553A2418)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }

    ridge(0.42, 0.14, 0.7, Color.lerp(color, Colors.white, 0.15)!);
    ridge(0.62, 0.12, 2.1, Color.lerp(color, Colors.black, 0.2)!);
    ridge(0.84, 0.10, 4.0, Color.lerp(color, Colors.black, 0.42)!);
  }

  @override
  bool shouldRepaint(covariant _MountainsPainter old) => old.color != color;
}

/// The trail between nodes: solid up to the current node, dashed beyond.
class PathPainter extends CustomPainter {
  PathPainter({required this.points, required this.done});

  final List<Offset> points;
  final int done;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i], b = points[i + 1];
      final walked = i < done;
      final paint = Paint()
        ..color = walked ? const Color(0xFFF3D27A) : const Color(0xAAFFFFFF)
        ..strokeWidth = walked ? 5 : 3
        ..strokeCap = StrokeCap.round;
      final ctrl = _ctrl(a, b, i);
      if (walked) {
        canvas.drawPath(
            Path()
              ..moveTo(a.dx, a.dy)
              ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy),
            paint..style = PaintingStyle.stroke);
      } else {
        for (var t = 0.0; t < 1; t += 0.08) {
          final p1 = _quad(a, ctrl, b, t), p2 = _quad(a, ctrl, b, t + 0.04);
          canvas.drawLine(p1, p2, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant PathPainter old) =>
      old.done != done || old.points != points;
}

Offset _quad(Offset a, Offset c, Offset b, double t) {
  final u = 1 - t;
  return a * (u * u) + c * (2 * u * t) + b * (t * t);
}

/// Fresh footprints walking ahead of the chaski along the trail from node
/// [i] (at [a]) to the next node (at [b]) — same curve as [PathPainter].
List<Widget> footprintsBetween(Offset a, Offset b, int i) {
  final ctrl = _ctrl(a, b, i);
  return [
    for (var k = 0; k < 4; k++)
      () {
        final t = 0.25 + k * 0.17;
        final pos = _quad(a, ctrl, b, t);
        final tangent = _quad(a, ctrl, b, t + 0.01) - pos;
        final normal = Offset(-tangent.dy, tangent.dx) / max(tangent.distance, 0.001);
        final c = pos + normal * (5.0 * (k.isEven ? 1 : -1));
        return Positioned(
          left: c.dx - 6,
          top: c.dy - 9,
          child: Transform.rotate(
              angle: atan2(tangent.dy, tangent.dx) + pi / 2,
              child: const Footprint()),
        );
      }(),
  ];
}

Offset _ctrl(Offset a, Offset b, int i) =>
    Offset((a.dx + b.dx) / 2 + (i.isEven ? 30 : -30), (a.dy + b.dy) / 2);

/// One footprint (sandal sole + toe), drawn in code — no art needed.
class Footprint extends StatelessWidget {
  const Footprint({super.key, this.color = const Color(0xCC2B1A10)});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 12,
      height: 18,
      child: CustomPaint(painter: _FootPainter(color)),
    );
  }
}

class _FootPainter extends CustomPainter {
  _FootPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    canvas.drawOval(Rect.fromLTWH(1, s.height * 0.3, s.width - 2, s.height * 0.7), p);
    canvas.drawOval(Rect.fromLTWH(2, 0, s.width - 4, s.height * 0.3), p);
  }

  @override
  bool shouldRepaint(covariant _FootPainter old) => old.color != color;
}

enum NodeState { done, current, locked }

/// A battle on the map. The boss node shows the guardian.
class MapNode extends StatefulWidget {
  const MapNode({
    super.key,
    required this.index,
    required this.chapter,
    required this.state,
    required this.healed,
    this.onTap,
  });

  final int index;
  final Chapter chapter;
  final NodeState state;
  final bool healed;
  final VoidCallback? onTap;

  @override
  State<MapNode> createState() => _MapNodeState();
}

class _MapNodeState extends State<MapNode> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boss = widget.index == bossNode;
    final size = boss ? 76.0 : 56.0;
    final current = widget.state == NodeState.current;
    final done = widget.state == NodeState.done;
    final ring = current
        ? const Color(0xFFFFE082)
        : done
            ? const Color(0xFFF3D27A)
            : Colors.white38;
    Widget inner;
    if (boss) {
      inner = GuardianPortrait(chapter: widget.chapter, sick: !widget.healed);
    } else if (done) {
      inner = const Icon(Icons.check, color: Colors.white, size: 28);
    } else {
      inner = Padding(
        padding: const EdgeInsets.all(10),
        child: Opacity(
          opacity: current ? 1 : 0.45,
          child: getCharAsset(
              const [chrt.pawn, chrt.bishop, chrt.rock, chrt.knight][widget.index % 4],
              player.black,
              false),
        ),
      );
    }
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, child) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? const Color(0xCC8A6A2A) : const Color(0xCC1B1B2A),
            border: Border.all(color: ring, width: current ? 4 : 2),
            boxShadow: current
                ? [
                    BoxShadow(
                        color: const Color(0xFFFFE082)
                            .withOpacity(0.35 + 0.4 * _pulse.value),
                        blurRadius: 10 + 12 * _pulse.value,
                        spreadRadius: 1 + 3 * _pulse.value)
                  ]
                : null,
          ),
          child: ClipOval(child: child),
        ),
        child: inner,
      ),
    );
  }
}

/// A guardian's face: its portrait art if present, else its piece emblem in a
/// circle (red, greyed and smoky when sick; gold when healed).
class GuardianPortrait extends StatelessWidget {
  const GuardianPortrait({super.key, required this.chapter, required this.sick});

  final Chapter chapter;
  final bool sick;

  @override
  Widget build(BuildContext context) {
    final color = Color(chapter.color);
    final fallback = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [
          sick ? const Color(0xFF4A4A44) : Color.lerp(color, Colors.white, 0.3)!,
          sick ? const Color(0xFF1E201C) : color,
        ]),
      ),
      padding: const EdgeInsets.all(10),
      child: ColorFiltered(
        colorFilter: sick ? sickFilter : _noFilter,
        child: getCharAsset(
            chapter.guardian, sick ? player.black : player.white, !sick),
      ),
    );
    return Image.asset(
      'assets/images/campaign/portrait_${chapter.id}_${sick ? 'sick' : 'healed'}.png',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}

/// The equipped joker; tap to choose among the earned ones.
class JokerChip extends StatelessWidget {
  const JokerChip(
      {super.key, required this.equipped, required this.owned, required this.onPick});

  final String? equipped;
  final List<String> owned;
  final void Function(String?) onPick;

  @override
  Widget build(BuildContext context) {
    if (owned.isEmpty) return const SizedBox.shrink();
    final l = Get.find<LanguageController>();
    return ActionChip(
      avatar: const Icon(Icons.auto_awesome, size: 16, color: Color(0xFFF3D27A)),
      backgroundColor: const Color(0xFF2A2238),
      side: const BorderSide(color: Color(0xFFF3D27A)),
      label: Text(
          equipped == null ? l.g('CampNoJoker') : l.g('camp_joker_$equipped'),
          style: const TextStyle(color: Colors.white, fontSize: 12)),
      onPressed: () => Get.bottomSheet(
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Color(0xFF1E1A2A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(l.g('CampChooseJoker'),
                style: const TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 8),
            for (final id in owned)
              ListTile(
                leading: Icon(
                    id == equipped ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: const Color(0xFFF3D27A)),
                title: Text(l.g('camp_joker_$id'),
                    style: const TextStyle(color: Colors.white)),
                subtitle: Text(l.g('camp_joker_${id}_desc'),
                    style: const TextStyle(color: Colors.white60)),
                onTap: () {
                  onPick(id);
                  Get.back();
                },
              ),
            ListTile(
              leading: Icon(
                  equipped == null ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: Colors.white54),
              title: Text(l.g('CampNoJoker'),
                  style: const TextStyle(color: Colors.white70)),
              onTap: () {
                onPick(null);
                Get.back();
              },
            ),
          ]),
        ),
      ),
    );
  }
}
