# 만든 기록

README 는 처음 쓰는 사람을 위한 글이라, 만든 경위와 시험한 범위는 여기에 모은다.
(2026-12-09 에 README 에서 옮겼다. 내용은 그대로다.)

## 왜 이렇게 만들었나

**증상.** 긴 작업을 시켜 놓고 자리를 뜨면 끝났는지 알 길이 없고, 알림이 와도 어느 창인지 찾아가야 했다.
처음에는 `~/.claude/hooks` 에 스크립트를 두고 `settings.json` 에 손으로 훅을 달았는데, 남에게 나눠 주려니
파일 복사 · 설정 편집 · 토픽 파일 만들기를 다 설명해야 했다. 플러그인으로 묶으면 설치 두 줄로 끝난다.

**정한 것과 근거.**

- **MCP 서버가 아니라 훅 플러그인.** 알림은 「Claude 가 부르는 도구」가 아니라 「일이 끝나면 저절로 나가는 것」이라
  훅이 맞다. MCP 로 만들면 Claude 가 부를 때만 나간다.
- **들머리(`hooks/notify.sh`) 하나가 OS 를 보고 갈라 준다.** `hooks.json` 의 명령은 한 줄이라 OS 마다 다르게 적을 수 없다.
  Windows 는 PowerShell 스크립트로 넘긴다 — 토스트는 PowerShell 에서만 띄울 수 있고 Windows 에는 jq 가 보통 없다.
- **토픽은 플러그인 설정(`userConfig`)에 둔다.** Claude Code 가 훅에 `CLAUDE_PLUGIN_OPTION_TOPIC` 환경변수로 넘겨 준다
  (2.1.312 에서 확인). 플러그인 폴더는 업데이트 때 통째로 바뀌므로 그 안에 토픽 파일을 두면 사라진다.
- **세션 주소는 `~/.claude/sessions/*.json` 에서 찾는다.** 훅 입력에는 `session_id` 만 있고 원격 제어용 ID(`bridgeSessionId`)가 없다.
- **훅은 비동기(`async`).** 알림 때문에 Claude 가 멈춰 기다리지 않게 한다.
- **토픽이 없으면 토스트도 안 띄운다.** 설치만 하고 설정을 안 한 사람에게 갑자기 PC 알림이 뜨면 무엇이 띄우는지 알기 어렵다.

**해 봤는데 버린 길.**

- *VS Code 창으로 바로 가기* (`vscode://anthropic.claude-code/open?session=…`). 주소는 동작하지만 VS Code 창이 여럿이면
  마지막에 쓴 창으로 가서 엉뚱한 창이 뜬다. 그래서 claude.ai 주소(폰 · 브라우저 · Desktop 앱 어디서나 같은 대화)로 정했다.
- *bash 스크립트 하나로 Windows 까지.* jq 를 깔게 해야 하고 토스트를 못 띄운다.
- *exFAT 드라이브의 폴더를 로컬 마켓플레이스로 쓰기.* `marketplace add` 는 설정에 선언하면 되지만 `plugin install` 이
  「경로가 마켓플레이스 폴더 안에 머물지 않는다」며 거절한다(2.1.312, exFAT 외장 드라이브). NTFS 드라이브의 폴더나 git 저장소로는 된다.

**대신 치른 값.**

- Windows 에 Git Bash 가 없으면 들머리가 돌지 않아 알림이 가지 않는다.
- macOS · Linux 는 jq 가 있어야 한다. 없으면 조용히 건너뛴다.
- ntfy 없이 PC 토스트만 쓰는 길은 없다.
- 비동기라서, `claude -p` 처럼 답하자마자 끝나는 실행에서는 훅이 다 돌기 전에 끊길 수 있다(시험에서 알림은 갔는데 기록 줄이 안 남은 적이 있다).
- 알림 문구는 한국어로 박혀 있다.

## 드는 비용

알림을 보내는 데 **모델 토큰은 쓰지 않는다.**

- **MCP 서버가 없다.** MCP 서버는 도구 설명이 세션마다 맥락에 실리고, 알림을 보낼 때마다 모델이 도구를 불러야 해서 토큰이 든다.
  이 플러그인은 훅이라 Claude Code 가 모델을 거치지 않고 스크립트를 직접 돌린다.
- **설정 스킬은 평소에 맥락에 실리지 않는다.** `disable-model-invocation` 을 켜서 `/ntfy-notify:setup` 을 직접 칠 때만 읽힌다.
  켜기 전에는 설명 글이 세션마다 약 160 토큰을 썼다(`claude plugin details` 추정). 켠 뒤 실제 세션에서 모델에게 스킬 목록을 물어
  이 스킬이 보이지 않는 것을 확인했다(2.1.312). `claude plugin details` 는 켠 뒤에도 약 55 라고 적는데, 이 값을 헤아리지 않는 추정이다.
- 설정 스킬을 부르면 그때 한 번 약 1,100 토큰을 읽는다. 알림이 안 올 때 보는 글은 따로 떼어 필요할 때만 읽는다.
- 그 밖에 드는 것: 훅이 돌 때마다 스크립트 실행 한 번(Windows 는 PowerShell 을 띄우느라 0.5초쯤, 비동기라 Claude 는 기다리지 않는다)과
  ntfy 서버로 가는 요청 한 번. ntfy.sh 는 무료다.

대신 치른 값: 「알림 설정해 줘」 라고 말로 해서는 설정 스킬이 저절로 불리지 않는다. `/ntfy-notify:setup` 이라고 쳐야 한다.

## 확인한 범위

Windows 11 · Claude Code 2.1.312 · Git Bash 에서 2026-12-09 에 본 것:

- `claude plugin validate` 통과, 로컬 마켓플레이스(C: 드라이브 폴더)에서 설치
- 실제 `claude -p` 실행에서 Stop 훅이 돌아 ntfy 서버에 도착 — 토픽 · `body_max` · `toast` · `server`(끝에 `/` 가 붙은 주소) 설정이 반영됨
- 훅 입력을 손으로 넣어 본 것: 권한 요청 알림(우선순위 4), 원격 제어 세션의 `click` 주소, 토픽 없음, 앞에 BOM 이 붙은 입력, 토스트 표시

Linux 는 같은 날 Docker 컨테이너에서 `tests/run.sh` 로 봤다(가짜 훅 입력 7가지를 넣고 ntfy 서버에 도착한 내용을 판정 13개로 확인). 전부 통과:

- ubuntu 24.04 (bash 5.2, jq 1.7) · ubuntu 20.04 (bash 5.0, jq 1.6) · alpine 3.20 (busybox 도구, jq 1.7.1)
- bash 3.2.57 (macOS 에 들어 있는 것과 같은 판, jq 1.8.2) — bash 문법이 맥에서 걸리지 않는지만 본 것이다
- jq · curl 이 없는 컨테이너에서는 `skip: jq not found` 를 남기고 0 으로 끝남

macOS 는 같은 날 GitHub Actions 의 macOS 러너(arm64, bash 3.2.57)에서 같은 `tests/run.sh` 로 봤다. 판정 13개 전부 통과 — Homebrew 의 jq 1.8.2 로 한 번, 맥에 들어 있는 jq 1.7.1-apple 로 한 번.

- 첫 실행은 10분 제한에 걸려 끊겼다. 시험 스크립트의 토픽 만들기(`tr -dc … </dev/urandom | head -c 24`)에서 `head` 가 끝나도 `tr` 이 멈추지 않았다(러너가 남은 `tr` 프로세스를 정리했다고 로그에 적었다). 읽을 양을 정해 주는 꼴(`head -c 1024 /dev/urandom | tr …`)로 바꿔 풀었다. 훅 스크립트에는 이런 줄이 없다 — 시험 스크립트와 설정 스킬의 예시에만 있었다.

**아직 못 본 것:**

- Linux · macOS 에서 Claude Code 에 플러그인으로 설치한 상태. 스크립트만 따로 돌렸다(설치와 설정값 전달은 Windows 에서 확인).
- Git Bash 가 없는 Windows.
- 폰에서 알림을 눌렀을 때 Claude 앱이 그 대화로 바로 가는지, Desktop 앱이 그 세션에 정확히 내려앉는지.
- 플러그인으로 설치한 상태에서의 권한 요청 알림(손으로 넣은 입력으로만 봤다).

## 고칠 때

- `claude-notify.ps1` 은 **UTF-8 BOM** 으로 저장한다. Windows PowerShell 5.1 은 BOM 없는 파일의 한글을 깨뜨린다.
- `.sh` 는 줄바꿈이 LF 여야 한다(`.gitattributes` 가 지켜 준다).
- 고친 뒤 `plugin.json` 의 `version` 을 올린다. 안 올리면 설치한 쪽에 새 판이 내려가지 않는다.
- macOS · Linux 쪽을 고쳤으면 `bash tests/run.sh` 를 돌린다(bash · curl · jq · 인터넷 필요. 무작위 토픽에 시험 문구만 보낸다).
  Windows 에서는 Docker 로: `docker run --rm -v "<저장소 경로>:/repo:ro" ubuntu:24.04 bash -c "apt-get update -qq && apt-get install -y -qq jq curl ca-certificates && bash /repo/tests/run.sh"`.
  맥의 bash 판은 `bash:3.2` 이미지(`apk add jq curl`)로 흉내 낸다.
- Windows 쪽을 손으로 시험: 훅 입력 JSON 을 파일로 만들어 `bash plugins/ntfy-notify/hooks/notify.sh < 입력.json`.
  `CLAUDE_PLUGIN_OPTION_TOPIC` 에 버릴 토픽을 주고, `https://ntfy.sh/<토픽>/json?poll=1&since=10m` 로 도착을 본다.
  PowerShell 에서 문자열을 파이프로 넣으면 앞에 BOM 이 붙거나 한글이 깨질 수 있어 파일로 넣는 쪽이 안전하다.
