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

## 새 벽·문·벽 장식 (12/20)

`tool/art/slice_walls_doors.py`가 제미나이 시트 세 장(벽 8x3, 위 문, 하좌우 문)을 잘라요.
쓰는 법과 시트 이름은 스크립트 맨 위 설명에 있어요. 이 그림이 들어오면서
`wall_side_l/r`, `door_open`, `door_barred`는 빠졌고, `fix_walls.py`는 예전 벽용이라 더 안 써요.

## 방 테두리 (12/20 오후)

한 칸씩 붙인 벽이 이어지지 않아서, 잼민이 통합 목업(09_던전_벽문장식_통합목업_프레임)을
`tool/art/slice_frame.py`로 잘라 방 둘레 테두리·문·위쪽 벽 장식으로 써요.
순서: `slice_walls_doors.py`(배경 벽돌) → `slice_frame.py`(테두리·문·장식).
