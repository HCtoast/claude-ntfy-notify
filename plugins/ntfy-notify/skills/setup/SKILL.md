---
name: setup
description: ntfy-notify 첫 설정 — 토픽 저장, 구독 안내, 시험 알림.
# 왜 켜 두나: 이게 없으면 이 스킬의 설명이 모든 세션의 맥락에 실려 매번 토큰을 쓴다(재 보니 약 160).
# 알림 플러그인이 평소에 쓰는 토큰은 0 이어야 해서, 사용자가 /ntfy-notify:setup 을 직접 칠 때만 읽히게 했다.
# 대신 치른 값: 「알림 설정해 줘」 라고 말로 해서는 이 스킬이 저절로 불리지 않는다.
disable-model-invocation: true
---

# ntfy-notify 설정

토픽이 비어 있으면 이 플러그인은 아무것도 보내지 않는다. 토픽은 **비밀번호처럼** 다룬다 — 이름을 아는 사람은 누구나 구독할 수 있다. 저장 명령 · 사용자에게 보여 주는 한 번 · 시험 알림 말고는 어디에도 적거나 보내지 않는다.

## 1. 지금 상태

```
claude plugin configure ntfy-notify@claude-ntfy-notify --json
```

`inputs.topic` 에 값이 있고 사용자가 바꾸자고 한 게 아니면 3번으로 간다.

## 2. 토픽 만들어 저장

사용자가 쓰던 토픽이 있으면 그것을, 없으면 무작위로 만든다.

- bash: `printf 'claude-%s\n' "$(head -c 1024 /dev/urandom | LC_ALL=C tr -dc 'a-z0-9' | head -c 24)"`
- PowerShell: `'claude-' + -join (1..24 | ForEach-Object { 'abcdefghijklmnopqrstuvwxyz0123456789'[(Get-Random -Maximum 36)] })`

```
printf '%s' '{"topic":"여기에-토픽"}' | claude plugin configure ntfy-notify@claude-ntfy-notify --values-stdin
```

적지 않은 설정은 그대로 남는다. 직접 띄운 서버를 쓰면 `server` 도 같은 방법으로 넣는다.

## 3. 구독 안내

사용자에게: 폰에 ntfy 앱을 깔고(iPhone 은 App Store, 안드로이드는 Play 스토어 · F-Droid), 구독 추가에서 토픽 이름을 그대로 넣는다. 직접 띄운 서버면 「다른 서버 사용」 에 주소를 넣는다.

## 4. 시험 알림

구독했다고 하면 보낸다. `TOPIC` 과 서버 주소는 1번의 값으로 채운다. Windows PowerShell 에서는 `curl.exe` 라고 적는다.

```
curl -sS -m 10 -H 'Content-Type: application/json' -d '{"topic":"TOPIC","title":"[시험] Claude Code","message":"ntfy-notify 설정 시험이에요."}' https://ntfy.sh
```

응답에 `"event":"message"` 가 있으면 서버가 받은 것이다. 폰에 왔는지는 사용자에게 묻는다.

## 5. 마무리로 알려 줄 것

- 설정은 새로 여는 세션부터 적용된다.
- 알림을 눌러 그 대화로 가려면 그 세션에 원격 제어(Remote Control)가 켜져 있어야 한다.
- `settings.json` 에 비슷한 알림 훅을 손으로 달아 뒀다면 알림이 두 번 온다. 사용자의 설정 파일은 묻고 나서 고친다.

알림이 안 온다고 하면 이 폴더의 `troubleshoot.md` 를 읽는다.
