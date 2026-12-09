# ntfy-notify

Claude Code 가 일을 마치거나 허락을 기다릴 때 [ntfy](https://ntfy.sh) 로 폰에 알려 주는 플러그인입니다.
알림을 누르면 그 대화가 바로 열립니다. Windows 에서는 PC 에도 알림이 뜹니다.

## 설치

Claude Code 안에서:

```
/plugin marketplace add HCtoast/claude-ntfy-notify
/plugin install ntfy-notify@claude-ntfy-notify
```

터미널에서 한 줄로 하려면(Claude Code 2.1.275 이상):

```
claude plugin install ntfy-notify --marketplace HCtoast/claude-ntfy-notify
```

## 시작하기

1. Claude Code 에서 `/ntfy-notify:setup` 을 부릅니다. 토픽을 만들어 저장하고 시험 알림을 보냅니다.
2. 폰에 ntfy 앱을 깔고 그 토픽을 구독합니다.
3. Claude Code 를 새로 엽니다. 그때부터 알림이 옵니다.

토픽이 비어 있으면 아무것도 보내지 않습니다. 토픽 이름을 아는 사람은 누구나 구독할 수 있으니 비밀번호처럼 다룹니다.

## 필요한 것

- Windows: Git for Windows
- macOS · Linux: `jq` 와 `curl`

## 들어 있는 것

- `hooks/hooks.json` — 작업이 끝났을 때와 권한 · 입력 요청이 떴을 때 도는 훅. 어떤 호출도 막거나 바꾸지 않습니다.
- `hooks/notify.sh` — 운영체제를 보고 아래 둘 중 하나로 넘깁니다.
- `hooks/claude-notify.ps1` — Windows 용(ntfy + PC 알림).
- `hooks/claude-notify.sh` — macOS · Linux 용(ntfy).
- `skills/setup` — 첫 설정 도우미. 직접 부를 때만 읽히고 평소에는 토큰을 쓰지 않습니다.

알림은 Claude 를 거치지 않고 나가므로 모델 토큰이 들지 않습니다.

설정값, 알림이 오지 않을 때 보는 법, 만든 까닭은 [저장소의 README](https://github.com/HCtoast/claude-ntfy-notify) 에 있습니다.
