# 알림이 안 올 때

설정 때마다 읽을 필요가 없어서 SKILL.md 에서 떼어 냈다. 차례로 본다.

1. 토픽이 저장돼 있는가 — `claude plugin configure ntfy-notify@claude-ntfy-notify --json` 의 `inputs.topic`.
2. 서버가 받는가 — SKILL.md 4번의 시험 알림.
3. 훅이 도는가 — 환경변수 `NTFY_NOTIFY_LOG` 에 파일 경로를 주고 Claude Code 를 다시 연 뒤 작업을 하나 끝내 본다. 그 파일에 한 줄이 남는다(토픽 · 본문은 적히지 않는다).
   - 줄이 없다 → 훅이 돌지 않았다. Windows 면 Git for Windows(Git Bash)가 깔려 있는지, 플러그인이 켜져 있는지 본다.
   - `skip: no topic` → 1번으로.
   - `skip: jq not found` → macOS · Linux 에 jq 를 깐다.
   - `ntfy=fail`, 또는 `http=` 가 200 이 아니다 → 서버 주소 · 네트워크.
4. `ntfy=ok` 인데 폰에 안 온다 — ntfy 앱의 알림 권한, 구독한 토픽 이름의 오타, 집중 모드.
