---
name: cn-mvc
description: "기능 이름을 받아 Flutter MVC 파일(model, service, controller, page)을 클린 아키텍처 계층에 맞춰 생성하는 명령어"
argument-hint: "<기능 이름>"
---

# CN-mvc

`$ARGUMENTS`로 받은 기능 이름으로 `templates/`의 템플릿을 채워 파일을 만든다.

## 이름 규칙

- 기능 이름이 없으면 파일을 만들지 않고 사용자에게 묻는다.
- `{{snake_name}}`: 소문자 스네이크 케이스 (예: `chat_room`). 폴더와 파일 이름에 쓴다.
- `{{PascalName}}`: 파스칼 케이스 (예: `ChatRoom`). 클래스 이름에 쓴다.

## 배치 규칙

경로는 프로젝트 루트 기준이다.

| 역할 | 템플릿 | 생성 위치 |
|---|---|---|
| Model | `model.dart.tmpl` | `lib/domain/{{snake_name}}/{{snake_name}}_model.dart` |
| Service | `service.dart.tmpl` | `lib/application/{{snake_name}}/{{snake_name}}_service.dart` |
| Controller | `controller.dart.tmpl` | `lib/presentation/{{snake_name}}/{{snake_name}}_controller.dart` |
| View | `page.dart.tmpl` | `lib/presentation/{{snake_name}}/{{snake_name}}_page.dart` |
| 테스트 | 없음 (직접 작성) | `test/presentation/{{snake_name}}/{{snake_name}}_page_test.dart` |

- 실제 저장이나 통신 구현은 `lib/infrastructure/{{snake_name}}/`에 둔다. 이 스킬은 만들지 않는다.

## 필수 규칙 (MUST)

- 이미 있는 파일은 덮어쓰지 않는다. 같은 기능의 파일이 있으면 멈추고 사용자에게 묻는다.
- 템플릿의 import 경로는 위 배치에 맞춰져 있으므로, 이름만 치환하고 그대로 쓴다.
- 계층 의존 방향을 지킨다. `domain`은 다른 계층을 import 하지 않고, `application`은 `domain`만 import 한다.
- 화면 코드는 `package:flutter/material.dart` 대신 `package:material_ui/material_ui.dart`를 import 한다.
- 테스트는 화면이 뜨는지와 + 버튼을 누르면 숫자가 0에서 1로 바뀌는지를 확인한다.
- `lib/main.dart`나 다른 화면에 연결하는 일은 사용자가 요청할 때만 한다.

## 마무리

1. 생성한 파일에 `{{`가 남아 있지 않은지 확인한다.
2. `flutter analyze`와 `flutter test`를 실행한다.
3. 만든 파일과 검사 결과를 짧게 알려 준다. 내용이 카운터 예제라는 점도 함께 알린다.
