// presentation 계층: 1층을 깬 뒤 나오는 "데모 끝" 안내 화면 (12/23)
//
// 계단 문으로 들어가면 게임 화면 위에 덮어 그려요. 왼쪽엔 고른 캐릭터가 등불 빛 속에 서 있고,
// 오른쪽엔 이번 판 기록(시간·쓰러뜨린 적·남은 영혼·바친 재·유물·특성)과 본편 안내가 있어요.
// 가로 화면이 낮은 휴대폰에서도 잘리지 않게, 넘치면 위아래로 밀어서 봐요.
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../domain/game/run_summary.dart';
import 'hero_layers.dart';
import 'palette.dart';

class DemoEndPanel extends StatefulWidget {
  final FloorRun run;
  final VoidCallback onHome;
  final VoidCallback onRetry;
  const DemoEndPanel({super.key, required this.run, required this.onHome, required this.onRetry});

  @override
  State<DemoEndPanel> createState() => _DemoEndPanelState();
}

class _DemoEndPanelState extends State<DemoEndPanel> with SingleTickerProviderStateMixin {
  late final AnimationController _glow =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  static const _gold = Color(0xFFE9C46A);
  static const _muted = Color(0xFFA9B0C6);

  @override
  Widget build(BuildContext context) {
    final s = widget.run.summary;
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        builder: (context, v, child) => Opacity(opacity: v, child: child),
        child: ColoredBox(
          color: const Color(0xF205070F),
          child: SafeArea(
            child: LayoutBuilder(builder: (context, box) {
              final narrow = box.maxWidth < 560;
              final hero = SizedBox(
                width: narrow ? 120 : 170,
                height: narrow ? 120 : 190,
                child: AnimatedBuilder(
                  animation: _glow,
                  builder: (context, _) => CustomPaint(
                    key: const Key('demo_end_hero'),
                    painter: _HeroGlowPainter(widget.run, _glow.value),
                  ),
                ),
              );
              final info = _Info(summary: s, floor: widget.run.floor, onHome: widget.onHome, onRetry: widget.onRetry);
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: narrow
                        ? Column(mainAxisSize: MainAxisSize.min, children: [hero, const SizedBox(height: 8), info])
                        : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                            hero,
                            const SizedBox(width: 24),
                            Expanded(child: info),
                          ]),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final RunSummary summary;
  final VoidCallback onHome;
  final VoidCallback onRetry;
  const _Info({required this.summary, required this.floor, required this.onHome, required this.onRetry});
  final int floor;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final c = s.character;
    final rows = <(String, String)>[
      ('캐릭터', '${c.heroName} (${c.koreanName})'),
      ('걸린 시간', s.timeText),
      ('쓰러뜨린 적', '${s.kills}마리'),
      ('남은 영혼', '${s.soulsLeft} / ${s.soulsMax}'),
      ('바친 재', '${s.ashOffered}개 · 로비에 저장됐어요'),
      ('유물', s.relics.isEmpty ? '없음' : s.relics.map((r) => r.koreanName).join(', ')),
      if (s.traits.isNotEmpty) ('고른 특성', '${s.traits.map((t) => t.koreanName).join(', ')} · 2층부터 적용돼요'),
    ];
    return Column(
      key: const Key('demo_end_panel'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$floor층을 지켜 냈어요',
            style: TextStyle(color: _DemoEndPanelState._gold, fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('WICK 데모는 여기까지예요. 끝까지 해 주셔서 고마워요.',
            style: TextStyle(color: WickColors.text, fontSize: 13)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF151A2C),
            border: Border.all(color: WickColors.oil.withValues(alpha: 0.7), width: 1.5),
          ),
          child: Column(children: [
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 84,
                    child: Text(label, style: const TextStyle(color: _DemoEndPanelState._muted, fontSize: 12)),
                  ),
                  Expanded(child: Text(value, style: const TextStyle(color: WickColors.text, fontSize: 12))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        const Text('본편에서는 계단 아래 2~5층과 새 보스들이 기다려요.',
            style: TextStyle(color: WickColors.text, fontSize: 12)),
        const SizedBox(height: 2),
        const Text('해 보면서 느낀 점을 들려주시면 본편에 담을게요.',
            style: TextStyle(color: _DemoEndPanelState._muted, fontSize: 12)),
        const SizedBox(height: 14),
        Row(children: [
          FilledButton(key: const Key('clear_home_button'), onPressed: onHome, child: const Text('홈으로')),
          const SizedBox(width: 10),
          OutlinedButton(key: const Key('clear_retry_button'), onPressed: onRetry, child: const Text('한 판 더')),
        ]),
      ],
    );
  }
}

/// 등불 빛 원 위에 고른 캐릭터를 크게 그려요. 그림이 아직 없으면 빛만 그려요.
class _HeroGlowPainter extends CustomPainter {
  final FloorRun run;
  final double pulse;
  _HeroGlowPainter(this.run, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.55);
    final r = size.shortestSide * (0.46 + 0.04 * pulse);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(colors: [
          WickColors.lanternGlow.withValues(alpha: 0.45 + 0.1 * pulse),
          WickColors.lanternGlow.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    // 발밑 그림자
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.86), width: size.width * 0.36, height: 8),
      Paint()..color = const Color(0x66000000),
    );
    final scale = max(2.0, (size.height / 34).floorToDouble());
    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.86);
    canvas.scale(scale);
    HeroLayers.draw(canvas, run, Offset.zero, 'down', false, run.elapsed);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeroGlowPainter old) => old.pulse != pulse;
}
