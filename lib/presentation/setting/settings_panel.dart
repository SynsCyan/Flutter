// presentation 계층: 환경 설정 창 (12/23 잼민이 로비 HTML 디자인)
//
// 돌 카드 틀 안에 [소리 켜기] · [배경음 볼륨] · [효과음 볼륨] · [안개·반딧불이 연출]이 있어요.
// 로비(오른쪽 위 톱니바퀴)와 게임 멈춤 창에서 열어요. 값은 바로 적용되고 저장돼요.
import 'package:material_ui/material_ui.dart';

import '../../application/audio/sound_player.dart';
import '../../application/setting/setting_service.dart';
import '../../domain/audio/sound.dart';
import '../../domain/setting/setting_model.dart';

const _goldSoft = Color(0xFFFFF6D2), _text = Color(0xFFEDE8F7), _muted = Color(0xFFA49DBE);
const _outline = Color(0xFF0B0A18), _stone0 = Color(0xFF1A1830);

TextStyle _ts(double size, Color color, {bool bold = false}) => TextStyle(
      fontFamily: 'Roboto',
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
      shadows: bold ? const [Shadow(color: _outline, offset: Offset(0, 2))] : null,
    );

Widget _art(String name, double w, double h) => Image.asset('assets/ui/lobby/$name.png',
    width: w, height: h, fit: BoxFit.fill, filterQuality: FilterQuality.none, gaplessPlayback: true);

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.onClose, this.ui = 1, SettingService? service}) : _service = service;

  final VoidCallback onClose;

  /// 화면 크기에 맞춘 배율(로비와 같아요)
  final double ui;
  final SettingService? _service;

  @override
  Widget build(BuildContext context) {
    final service = _service ?? SettingService.current;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final v = service.value;
        return Container(
          key: const Key('settings_panel'),
          width: 372 * ui,
          constraints: BoxConstraints(minHeight: 202 * ui),
          padding: EdgeInsets.fromLTRB(34 * ui, 28 * ui, 34 * ui, 28 * ui), // 돌 틀 모서리에 글자가 걸치지 않게 HTML보다 조금 넓혀요
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/ui/lobby/ui_card_gold.png'),
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            ),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: EdgeInsets.only(bottom: 8 * ui),
              margin: EdgeInsets.only(bottom: 11 * ui),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _stone0, width: 2 * ui))),
              child: Row(children: [
                Text('환경 설정', style: _ts(14 * ui, _goldSoft, bold: true)),
                const Spacer(),
                GestureDetector(
                  key: const Key('settings_close'),
                  onTap: () {
                    Sounds.current.play(Sfx.uiClick);
                    onClose();
                  },
                  child: _art('ui_close', 28 * ui, 28 * ui),
                ),
              ]),
            ),
            _ToggleRow(
              key: const Key('settings_sound'),
              label: '소리',
              on: v.soundOn,
              onArt: 'ui_toggle_on',
              ui: ui,
              onTap: () {
                service.toggleSound();
                Sounds.current.play(Sfx.uiClick);
              },
            ),
            _VolumeRow(
              key: const Key('settings_music'),
              label: '배경음 볼륨',
              value: v.musicVolume,
              thumb: 'ui_thumb_gold',
              ui: ui,
              onChanged: service.setMusicVolume,
            ),
            _VolumeRow(
              key: const Key('settings_sfx'),
              label: '효과음 볼륨',
              value: v.sfxVolume,
              thumb: 'ui_thumb_cyan',
              ui: ui,
              onChanged: service.setSfxVolume,
              // 손을 떼면 그 크기로 한 번 들려줘요.
              onEnd: () => Sounds.current.play(Sfx.uiClick),
            ),
            _ToggleRow(
              key: const Key('settings_ambience'),
              label: '안개 · 반딧불이 연출',
              on: v.ambience,
              onArt: 'ui_toggle_on_cyan',
              ui: ui,
              last: true,
              onTap: () {
                service.toggleAmbience();
                Sounds.current.play(Sfx.uiClick);
              },
            ),
          ]),
        );
      },
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    super.key,
    required this.label,
    required this.on,
    required this.onArt,
    required this.ui,
    required this.onTap,
    this.last = false,
  });
  final String label;
  final bool on;
  final String onArt;
  final double ui;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 11 * ui),
      child: Row(children: [
        Expanded(child: Text(label, style: _ts(12 * ui, _text))),
        Semantics(
          toggled: on,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: _art(on ? onArt : 'ui_toggle_off', 56 * ui, 28 * ui),
          ),
        ),
      ]),
    );
  }
}

/// 네모난 도트 볼륨 막대: 누르거나 끌어서 바꿔요.
class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    super.key,
    required this.label,
    required this.value,
    required this.thumb,
    required this.ui,
    required this.onChanged,
    this.onEnd,
  });
  final String label;
  final double value;
  final String thumb;
  final double ui;
  final ValueChanged<double> onChanged;
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) {
    final thumbSize = 22 * ui;
    return Padding(
      padding: EdgeInsets.only(bottom: 11 * ui),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text(label, style: _ts(12 * ui, _text)),
          const Spacer(),
          Text(SettingModel.percent(value), style: _ts(12 * ui, _muted)),
        ]),
        SizedBox(height: 6 * ui),
        LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          // 손잡이 가운데가 움직이는 길: 막대 안쪽 여백 4픽셀 + 손잡이 반
          final inset = 4 * ui + thumbSize / 2;
          double at(double dx) => ((dx - inset) / (w - inset * 2)).clamp(0.0, 1.0);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => onChanged(at(d.localPosition.dx)),
            onTapUp: (_) => onEnd?.call(),
            onHorizontalDragUpdate: (d) => onChanged(at(d.localPosition.dx)),
            onHorizontalDragEnd: (_) => onEnd?.call(),
            child: SizedBox(
              height: thumbSize + 4 * ui,
              child: Stack(alignment: Alignment.centerLeft, children: [
                Positioned(left: 0, right: 0, child: _art('ui_track', w, 20 * ui)),
                Positioned(
                  left: inset + (w - inset * 2) * value - thumbSize / 2,
                  child: _art(thumb, thumbSize, thumbSize),
                ),
              ]),
            ),
          );
        }),
      ]),
    );
  }
}
