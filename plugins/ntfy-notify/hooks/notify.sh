#!/bin/sh
# 훅의 들머리. 운영체제를 보고 알맞은 스크립트로 넘긴다. 표준 입력(훅 JSON)은 그대로 이어진다.
#
# 왜 들머리를 따로 두나: hooks.json 의 명령은 한 줄이라 OS 마다 다르게 적을 수 없다.
# 왜 Windows 는 PowerShell 로 넘기나: (1) PC 토스트는 PowerShell 에서만 띄울 수 있고
# (2) Windows 에는 jq 가 보통 없다. claude-notify.sh 는 jq 가 있어야 돈다.
# 대신 치른 값: Windows 에서는 Git Bash(Git for Windows)가 있어야 이 들머리가 돈다.
# Claude Code 는 Git Bash 가 있으면 훅을 거기서 돌리고, 없으면 PowerShell 에서 돌리는데
# 그때는 이 파일을 못 읽어 알림이 가지 않는다(README 「안 되는 환경」).
#
# 훅이 실패해도 Claude 를 막으면 안 되므로 어떤 경우에도 0 으로 끝낸다.

here=$(cd "$(dirname -- "$0")" 2>/dev/null && pwd) || exit 0

case "$(uname -s 2>/dev/null)" in
  MINGW*|MSYS*|CYGWIN*)
    ps1="$here/claude-notify.ps1"
    # powershell.exe 는 /c/Users/... 꼴 경로를 모른다. cygpath 로 C:\Users\... 꼴로 바꾼다.
    if command -v cygpath >/dev/null 2>&1; then ps1=$(cygpath -w "$ps1"); fi
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ps1"
    ;;
  *)
    bash "$here/claude-notify.sh"
    ;;
esac
exit 0
