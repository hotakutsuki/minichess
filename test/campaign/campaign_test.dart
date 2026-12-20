import 'package:flutter_test/flutter_test.dart';
import 'package:inti_the_inka_chess_game/app/campaign/campaign_data.dart';
import 'package:inti_the_inka_chess_game/app/campaign/campaign_progress.dart';
import 'package:inti_the_inka_chess_game/app/engine/rule_modifier.dart';

void main() {
  group('campaign data', () {
    test('5 chapters: guardians with 2 lives, Inti with 3 on the 5×4 board', () {
      expect(campaignChapters.length, 5);
      for (final c in campaignChapters.take(4)) {
        expect(c.lives.length, 2, reason: c.id);
        expect(c.finalBoard, isFalse);
      }
      expect(campaignChapters.last.id, 'inti');
      expect(campaignChapters.last.lives.length, 3);
      expect(campaignChapters.last.finalBoard, isTrue);
      expect(campaignChapters.last.lives.last.checkmate, isTrue);
      expect(campaignChapters.last.lives.last.mirror, isTrue);
    });

    test('every life builds fresh modifiers and every joker builds', () {
      for (final c in campaignChapters) {
        for (final l in c.lives) {
          final a = l.buildModifiers(), b = l.buildModifiers();
          expect(a.length, l.powers.length);
          for (var i = 0; i < a.length; i++) {
            expect(identical(a[i], b[i]), isFalse);
          }
        }
        for (final j in c.jokerIds) {
          expect(buildJoker(j), isA<RuleModifier>());
        }
      }
    });

    test('a joker flips the boss side', () {
      expect(buildPower('wind', bossSide['wind']!).side, ModifierSide.antagonist);
      expect(buildJoker('wind').side, ModifierSide.protagonist);
      expect(buildJoker('wither').side, ModifierSide.antagonist);
    });
  });

  group('CampaignProgress', () {
    test('winNode walks 5 nodes then moves to the next chapter', () {
      final p = CampaignProgress();
      for (var i = 0; i < 4; i++) {
        p.winNode();
      }
      expect(p.node, 4);
      expect(p.atBoss, isTrue);
      p.winNode();
      expect(p.chapter, 1);
      expect(p.node, 0);
      expect(p.healedCount, 1);
    });

    test('completed after 25 wins; further wins are ignored', () {
      final p = CampaignProgress();
      for (var i = 0; i < 25; i++) {
        p.winNode();
      }
      expect(p.completed, isTrue);
      expect(p.currentChapter, isNull);
      p.winNode();
      expect(p.chapter, 5);
      expect(p.healedCount, 5);
    });

    test('round-trips through JSON', () {
      final p = CampaignProgress(chapter: 2, node: 3)
        ..addJoker('wind')
        ..seenStories.add('intro_kuntur');
      final q = CampaignProgress.decode(p.encode());
      expect(q.chapter, 2);
      expect(q.node, 3);
      expect(q.jokers, ['wind']);
      expect(q.equipped, 'wind');
      expect(q.seenStories, {'intro_kuntur'});
    });

    test('garbage or out-of-range saves fall back to a fresh campaign', () {
      for (final raw in [null, '', 'nope', '{}', '{"chapter":9,"node":0,"jokers":[],"seen":[]}',
        '{"chapter":0,"node":7,"jokers":[],"seen":[]}']) {
        final p = CampaignProgress.decode(raw);
        expect(p.chapter, 0, reason: '$raw');
        expect(p.node, 0, reason: '$raw');
      }
    });
  });
}
