# 그림 시트 자르기

시안님 개인 드라이브 `심지 게임 프로젝트/그래픽` 폴더의 제미나이 시트를 잘라
`assets/sprites/`에 16픽셀 기준 그림으로 넣는 스크립트예요.

1. 시트를 한 폴더(예: `art-in/`)에 아래 이름으로 받아요:
   tiles, objects, props, flames, rat, ratking, blob, hero, owl (모두 `.png`)
2. `python3 -I tool/art/slice.py art-in assets/sprites`

- 분홍(마젠타) 배경은 투명하게, 가장자리 분홍빛은 지워요.
- 오른쪽 아래 제미나이 별 표시는 쓰지 않는 칸에 있거나(캐릭터 마지막 칸),
  좌우가 같은 계단 그림은 왼쪽 반을 뒤집어 덮어서 지워요.
- 젤다 오마주 방 그림(04_비밀은둔자방)은 아직 안 써요.
