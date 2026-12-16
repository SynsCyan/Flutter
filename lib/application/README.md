# application (애플리케이션 계층)

도메인 규칙을 엮어서 **게임에서 일어나는 일 하나하나(유스케이스)**를 처리하는 곳이에요.

- 담을 것: 새 판 시작하기, 다음 방으로 이동하기, 강화 고르기, 재로 영구 강화 사기 같은 흐름
- 저장이 필요하면 "저장해 줘"라는 약속(인터페이스)만 여기서 정하고, 실제 저장은 infrastructure가 해요.
- 지킬 것: domain만 import 하고, presentation이나 infrastructure는 import 하지 않아요.
