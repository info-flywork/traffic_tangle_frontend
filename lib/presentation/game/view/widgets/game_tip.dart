part of '../game_view.dart';

/// Bandın içeriği (metinler LocaleKeys + args).
typedef GameBand = ({String title, String? body, bool error, String? step});

String _colorName(CarColor c) => switch (c) {
  CarColor.red => LocaleKeys.game_engine_color_red.tr(),
  CarColor.blue => LocaleKeys.game_engine_color_blue.tr(),
  CarColor.yellow => LocaleKeys.game_engine_color_yellow.tr(),
  CarColor.green => LocaleKeys.game_engine_color_green.tr(),
};

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Rengin sembolsüz adı ("yeşil ■" → "yeşil").
String _colorWord(CarColor c) => _colorName(c).split(' ').first;

String _dirName(HintDirection d) => switch (d) {
  HintDirection.left => LocaleKeys.game_engine_dir_left.tr(),
  HintDirection.right => LocaleKeys.game_engine_dir_right.tr(),
  HintDirection.up => LocaleKeys.game_engine_dir_up.tr(),
  HintDirection.down => LocaleKeys.game_engine_dir_down.tr(),
};

String _sideName(GateSide s) => switch (s) {
  GateSide.left => LocaleKeys.game_side_left.tr(),
  GateSide.right => LocaleKeys.game_side_right.tr(),
  GateSide.top => LocaleKeys.game_side_top.tr(),
  GateSide.bottom => LocaleKeys.game_side_bottom.tr(),
};

GameBand _band(
  String title, [
  String? body,
  bool error = false,
  String? step,
]) => (title: title, body: body, error: error, step: step);

GameBand? _noticeBand(GameNotice n) {
  final gate = n.gate;
  switch (n.kind) {
    case GameNoticeKind.wrongGate:
      final c = n.color!;
      return _band(
        LocaleKeys.game_wrong_gate_title.tr(),
        LocaleKeys.game_wrong_gate_message.tr(
          args: [_cap(_colorName(c)), _colorName(c)],
        ),
        true,
      );
    case GameNoticeKind.gateLocked:
      final lock = gate!.lock;
      if (lock == null) return null;
      return _band(
        LocaleKeys.game_locked_title.tr(),
        LocaleKeys.game_locked_message.tr(
          args: [
            _cap(_colorName(gate.color)),
            '${lock.count}',
            _colorName(lock.color),
          ],
        ),
      );
    case GameNoticeKind.gateOpened:
      return _band(
        LocaleKeys.game_opened_title.tr(),
        LocaleKeys.game_opened_message.tr(
          args: [_cap(_colorWord(gate!.color))],
        ),
      );
    case GameNoticeKind.lowMoves:
      return _band(
        LocaleKeys.game_low_moves_title.tr(),
        LocaleKeys.game_low_moves_body.tr(args: ['${GameConfig.hintPrice}']),
      );
    case GameNoticeKind.hint:
      final h = n.hint!;
      final g = h.gate;
      final where = g == null
          ? LocaleKeys.game_hint_body_slide.tr()
          : LocaleKeys.game_hint_body_exit.tr(
              args: [_sideName(g.side), _colorName(g.color)],
            );
      final paid = n.price > 0
          ? ' ${LocaleKeys.game_hint_paid.tr(args: [
              '${n.price}',
              '${n.coinsBefore}',
              '${n.coinsBefore - n.price}',
            ])}'
          : '';
      return _band(
        LocaleKeys.game_hint_title.tr(
          args: [_colorName(h.color), _dirName(h.direction)],
        ),
        '$where$paid',
      );
  }
}

GameBand? _bandFor(GameReady s) {
  final n = s.notice;
  if (n != null) return _noticeBand(n);
  if (s.phase == GamePhase.wandPicking) {
    return _band(LocaleKeys.game_wand_hint.tr());
  }
  if (s.phase == GamePhase.colorPicking) {
    return _band(LocaleKeys.game_color_pick_hint.tr());
  }
  if (s.isTutorial) {
    return _band(
      LocaleKeys.game_tip_title.tr(),
      LocaleKeys.game_tip_body.tr(),
      false,
      '${s.tutorialStep.clamp(1, 3)}/3',
    );
  }
  // Bölüm kuralı artık tahtanın üstündeki Talimat balonunda.
  return null;
}

/// Popup'ı gösterir; içerik değişince [GameConfig.noticeSeconds] sonra
/// kendiliğinden kaybolur. Eğitim / sihirli çubuk yönergesi kalıcıdır.
class _TipOverlay extends StatefulWidget {
  const _TipOverlay({required this.band, required this.persistent});

  final GameBand? band;
  final bool persistent;

  @override
  State<_TipOverlay> createState() => _TipOverlayState();
}

class _TipOverlayState extends State<_TipOverlay> {
  GameBand? _shown;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _show(widget.band);
  }

  @override
  void didUpdateWidget(_TipOverlay old) {
    super.didUpdateWidget(old);
    if (widget.band != old.band || widget.persistent != old.persistent) {
      _show(widget.band);
    }
  }

  void _show(GameBand? band) {
    _timer?.cancel();
    _shown = band;
    if (band != null && !widget.persistent) {
      _timer = Timer(
        Duration(milliseconds: (GameConfig.noticeSeconds * 1000).round()),
        () {
          if (mounted) setState(() => _shown = null);
        },
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = _shown;
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: AppMotion.fast,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.96, end: 1.0).animate(anim),
            alignment: Alignment.topCenter,
            child: child,
          ),
        ),
        child: b == null
            ? const SizedBox.shrink(key: ValueKey('none'))
            : GameTip(key: ValueKey('${b.title}|${b.body}|${b.step}'), band: b),
      ),
    );
  }
}

/// Figma AlertTip: beyaz kart, renkli kenar, solda yuvarlak rozet, altta
/// kuyruk. Bilgi = mavi bayrak, hata = kırmızı çarpı.
class GameTip extends StatelessWidget {
  const GameTip({required this.band, super.key});

  final GameBand band;

  @override
  Widget build(BuildContext context) {
    final b = band;
    final edge = b.error ? const Color(0xFFE84639) : ColorName.colorBlue400;
    final bottom = b.error ? const Color(0xFFFFF3F1) : const Color(0xFFF2F7FF);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.fromLTRB(80, 8, 16, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: edge, width: 3),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, bottom],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x470D2659), // rgba(13,38,89,.28)
                offset: Offset(0, 6),
                blurRadius: 7,
              ),
            ],
          ),
          child: Row(
            spacing: 10,
            children: [
              Expanded(child: _TipTexts(band: b)),
              if (b.step != null) _TipStep(step: b.step!),
            ],
          ),
        ),
        // Rozet kartın sol kenarına dikeyde ortalı biner.
        Positioned(
          left: b.error ? -7 : 4,
          top: 0,
          bottom: 0,
          child: Center(child: _TipBadge(error: b.error)),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: -13,
          child: Center(
            child:
                (b.error
                        ? Assets.icons.icTipErrorTail
                        : Assets.icons.icTipInfoTail)
                    .svg(width: 28, height: 16),
          ),
        ),
      ],
    );
  }
}

/// 66 px rozet: daire + parlama + sembol (Figma Rozet katmanları).
class _TipBadge extends StatelessWidget {
  const _TipBadge({required this.error});

  final bool error;

  @override
  Widget build(BuildContext context) {
    const i = Assets.icons;
    final shadow = error ? const Color(0x59B8261C) : const Color(0x591C55C2);
    return SizedBox.square(
      dimension: 66,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: shadow, offset: const Offset(0, 4), blurRadius: 4),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              left: 1.09,
              top: 1.09,
              child: (error ? i.icTipErrorCircle : i.icTipInfoCircle).svg(
                width: 63.8125,
                height: 63.8125,
              ),
            ),
            Positioned(
              left: 13.4,
              top: 11.35,
              child: (error ? i.icTipErrorShine : i.icTipInfoShine).svg(
                width: 26.8125,
                height: 12.375,
              ),
            ),
            if (error)
              Positioned(
                left: 23.32,
                top: 23.32,
                child: i.icTipErrorGlyph.svg(width: 19.3688, height: 19.3688),
              )
            else
              Positioned(
                left: 20.22,
                top: 16.82,
                child: i.icTipInfoGlyph.svg(width: 25.5564, height: 33.6),
              ),
          ],
        ),
      ),
    );
  }
}
