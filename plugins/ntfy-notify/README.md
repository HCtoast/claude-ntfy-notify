# ntfy-notify

Claude Code 작업이 끝나거나 권한 요청 · 입력 요청이 뜨면 [ntfy](https://ntfy.sh) 로 폰에 알림을 보낸다.
원격 제어(Remote Control)가 켜진 세션이면 알림을 눌러 그 대화로 바로 간다. Windows 에서는 PC 토스트도 띄운다.

## 설치

터미널에서 한 줄(Claude Code 2.1.275 이상):

```
claude plugin install ntfy-notify --marketplace HCtoast/claude-ntfy-notify
```

또는 Claude Code 안에서:

```
/plugin marketplace add HCtoast/claude-ntfy-notify
/plugin install ntfy-notify@claude-ntfy-notify
```

## 쓰는 법

1. 설치한 뒤 Claude Code 에서 `/ntfy-notify:setup` 을 부른다 — 토픽을 만들어 저장하고 시험 알림을 보낸다.
2. 폰에 ntfy 앱을 깔고 그 토픽을 구독한다.
3. Claude Code 를 새로 연다. 그때부터 알림이 온다.

토픽이 비어 있으면 아무것도 보내지 않는다. 토픽은 아는 사람 누구나 구독할 수 있으니 비밀번호처럼 다룬다.

## 필요한 것

- Windows: Git for Windows(Git Bash)
- macOS · Linux: bash, curl, jq

## 들어 있는 것

- `hooks/hooks.json` — Stop, Notification(권한 요청 · 입력 요청) 훅. 어떤 호출도 막거나 바꾸지 않는다.
- `hooks/notify.sh` — 들머리. OS 를 보고 아래 둘 중 하나로 넘긴다.
- `hooks/claude-notify.ps1` — Windows 용(ntfy + 토스트).
- `hooks/claude-notify.sh` — macOS · Linux 용(ntfy).
- `skills/setup` — 첫 설정 도우미. 직접 칠 때만 읽히고 평소에는 맥락에 실리지 않는다.

MCP 서버가 없고 훅은 모델을 거치지 않으므로, 알림을 보내는 데 모델 토큰은 들지 않는다.

설정값, 만든 까닭, 확인한 범위, 알림이 안 올 때 보는 법은 저장소 맨 위의 README 에 있다.
