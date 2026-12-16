---
name: CN-git
description: "깃허브에 푸시하는 명령어"
disable-model-invocation: true
---

```
git add .
git commit -m "$message"
git push
```

## 필수 규칙 (MUST)

### $message 자동 생성
- `$message`는 사용자가 입력하지 않는다. Claude가 실행할 때마다 새로 작성해서 위 명령어의 `$message` 자리에 넣는다.
- 작성하기 전에 반드시 `git status`와 `git diff`를 실행해서 실제로 바뀐 내용을 확인한다. 이미 add된 내용은 `git diff --staged`로 본다. 새 파일은 직접 열어서 내용을 확인한다.
- 메시지는 이번 변경 내용만을 근거로 쓴다. diff에 없는 내용을 지어내지 않고, 이전 커밋 메시지를 그대로 다시 쓰지 않는다.
- 사용자가 명령어 뒤에 설명을 적었다면($ARGUMENTS) 그 내용을 우선 반영한다.

### $message 형식
- `<type>(<scope>): <요약>`
- type: `feat`(새 기능) / `fix`(버그 수정) / `refactor`(구조 개선) / `docs`(문서) / `style`(포맷) / `test`(테스트) / `chore`(설정·패키지 등)
- scope: 바뀐 위치. `domain`, `application`, `infrastructure`, `presentation`, `frontend`, `mobile`, `db`, `ai`, `config` 중 가장 중심이 되는 하나를 쓴다. 애매하면 생략한다.
- 요약: 한국어로 50자 이내, "~추가", "~수정"처럼 짧게 끝낸다.
- 예: `feat(domain): User 엔티티와 이메일 값 객체 추가`

### 안전 규칙
- 변경 사항이 없으면 커밋하지 않고 사용자에게 알린다.
- `.env`, `*.pem`, `*.key`, `credentials*` 같은 비밀 정보 파일이 커밋 대상에 있으면 멈추고 사용자에게 묻는다.
- `git push --force`는 사용하지 않는다.
- 원격 브랜치가 없다는 오류가 나면 `git push -u origin HEAD`로 다시 푸시한다.
- 끝나면 사용한 커밋 메시지와 푸시 결과를 한두 줄로 알려 준다.