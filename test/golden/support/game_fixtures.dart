import 'dart:io';

import 'package:traffic_tangle/data/repository/level_repository.dart';
import 'package:traffic_tangle/domain/game/game_notice.dart';
import 'package:traffic_tangle/domain/game/game_session.dart';
import 'package:traffic_tangle/domain/game/level.dart';
import 'package:traffic_tangle/domain/game/level_generator.dart';
import 'package:traffic_tangle/presentation/game/bloc/game_state.dart';
import 'package:traffic_tangle/presentation/game/game_args.dart';

/// Katalogdan bölüm (golden'lar gerçek dosyayı okur).
Future<LevelDefinition> catalogLevel(int number) => LevelRepository(
  loadAsset: (p) => File(p).readAsString(),
).getLevel(number);

/// Referans karesindeki durağan oyun durumu (kontrolcü başlatılmaz: aşama
/// `intro` ya da modal; süre 01:24'te sabit).
GameReady gameFixture(
  LevelDefinition level, {
  GamePhase phase = GamePhase.intro,
  GameNotice? notice,
  int coins = 350,
  GameLaunchMode mode = GameLaunchMode.play,
  int hintPrice = 100,
  int cardPrice = 100,
  bool tutorial = false,
  bool hint = false,
  bool outOfMoves = false,
  bool hintNotice = false,
}) {
  final session = GameSession(level);
  final hinted = hint || hintNotice ? session.findHint() : null;
  if (hinted != null) session.showHint(hinted);
  return GameReady(
    session: session,
    snapshot: session.snapshot,
    phase: phase,
    mode: tutorial ? GameLaunchMode.tutorial : mode,
    notice: hintNotice
        ? GameNotice(
            GameNoticeKind.hint,
            hint: hinted,
            coinsBefore: 350,
            price: 100,
          )
        : notice,
    coins: coins,
    freezeCount: 2,
    wandCount: 1,
    hintPrice: hintPrice,
    cardPrice: cardPrice,
    tutorialStep: tutorial ? 1 : 0,
    tutorialHint: tutorial ? session.findHint() : null,
    outOfMoves: outOfMoves,
  );
}

LevelDefinition get b01 => HandmadeLevels.b01;
LevelDefinition get b07 => HandmadeLevels.b07;
LevelDefinition get b09 => HandmadeLevels.b09;

/// Figma karelerindeki tahta düzeni (6×6; level_intro / game_board referansı).
LevelDefinition figmaBoard({
  int number = 9,
  int? moveLimit,
  bool lockedGreen = false,
}) => LevelDefinition.parse(
  number: number,
  board: const ['..RR..', '..b...', 'RRb..b', '.g...b', '.gYYY.', '...GG.'],
  gates: [
    'B@top:2',
    'R@left:2',
    'Y@right:4',
    if (lockedGreen) 'G@bottom:1!R2' else 'G@bottom:1',
  ],
  moveLimit: moveLimit,
);

/// Öğretici karesi (B01): kırmızı → sağ kapı, mavi, sarı otobüs.
LevelDefinition tutorialBoard() => LevelDefinition.parse(
  number: 1,
  board: const ['......', '......', '.RR...', '....b.', '....b.', 'YYY...'],
  gates: const ['R@right:2', 'B@bottom:4', 'Y@left:5'],
  features: const {LevelFeature.tutorial},
);
