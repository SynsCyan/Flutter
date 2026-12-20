// presentation 계층: 올빼미 상점 카운터 피규어 2개의 임시 그림
//
// 정식 도트 스프라이트가 나오기 전까지 도형으로 그려요.
// 참고 그림: 그래픽 폴더 09_NPC_상인/02_올빼미상인_오마주피규어2종_램프최종.png 아래 줄.
import 'package:flutter/widgets.dart';

import '../../domain/game/owl_figurine.dart';

class FigurinePainter extends CustomPainter {
  final OwlFigurine figurine;
  const FigurinePainter(this.figurine);

  static const _cream = Color(0xFFF3E9CF);
  static const _tear = Color(0xFF7FE3E8);
  static const _flame = Color(0xFFFFC24A);
  static const _ink = Color(0xFF2B2230);
  static const _brass = Color(0xFFD9922E);
  static const _glow = Color(0xFFFFB347);
  static const _cap = Color(0xFF5566A8);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    switch (figurine) {
      case OwlFigurine.weepingCandle:
        // 불꽃
        canvas.drawOval(Rect.fromCenter(center: Offset(w * .5, h * .14), width: w * .16, height: h * .2), Paint()..color = _flame);
        // 몸통(녹아 흘러내린 양초)
        final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * .22, h * .28, w * .56, h * .6), const Radius.circular(6));
        canvas.drawRRect(body, Paint()..color = _cream);
        // 눈(아래로 처진 선)과 입
        final ink = Paint()..color = _ink..strokeWidth = 2..style = PaintingStyle.stroke;
        canvas.drawLine(Offset(w * .34, h * .5), Offset(w * .42, h * .53), ink);
        canvas.drawLine(Offset(w * .66, h * .5), Offset(w * .58, h * .53), ink);
        canvas.drawArc(Rect.fromCenter(center: Offset(w * .5, h * .7), width: w * .14, height: h * .08), 3.4, 2.6, false, ink);
        // 눈물 두 줄기와 바닥 웅덩이
        final tear = Paint()..color = _tear;
        canvas.drawRect(Rect.fromLTWH(w * .36, h * .55, w * .05, h * .3), tear);
        canvas.drawRect(Rect.fromLTWH(w * .59, h * .55, w * .05, h * .3), tear);
        canvas.drawOval(Rect.fromCenter(center: Offset(w * .5, h * .92), width: w * .9, height: h * .1), tear);
      case OwlFigurine.faceLantern:
        // 꼭대기 심지 불꽃과 둥근 뚜껑(총알 머리)
        canvas.drawOval(Rect.fromCenter(center: Offset(w * .5, h * .06), width: w * .1, height: h * .1), Paint()..color = _flame);
        canvas.drawArc(Rect.fromLTWH(w * .26, h * .1, w * .48, h * .34), 3.14159, 3.14159, true, Paint()..color = _cap);
        // 황동 몸통과 빛나는 유리
        canvas.drawRect(Rect.fromLTWH(w * .22, h * .27, w * .56, h * .63), Paint()..color = _brass);
        canvas.drawRect(Rect.fromLTWH(w * .3, h * .35, w * .4, h * .45), Paint()..color = _glow);
        // 무표정한 얼굴
        final ink = Paint()..color = _ink;
        canvas.drawRect(Rect.fromLTWH(w * .38, h * .52, w * .05, h * .06), ink);
        canvas.drawRect(Rect.fromLTWH(w * .57, h * .52, w * .05, h * .06), ink);
        canvas.drawRect(Rect.fromLTWH(w * .45, h * .66, w * .1, h * .025), ink);
    }
  }

  @override
  bool shouldRepaint(FigurinePainter old) => old.figurine != figurine;
}
