#!/usr/bin/env bash
# macOS · Linux 용 훅(hooks/notify.sh → claude-notify.sh)을 가짜 훅 입력으로 돌려 보고,
# ntfy 서버에 실제로 도착한 내용을 읽어 맞는지 본다.
#
#   bash tests/run.sh
#
# 필요한 것: bash, curl, jq, 인터넷. 무작위로 만든 토픽에 정해진 시험 문구만 보낸다(개인 정보 없음).
# NTFY_SERVER 를 주면 그 서버로 보낸다.
#
# 왜 서버까지 보내나: 스크립트가 만든 JSON 이 맞아 보여도 서버가 받아들이는지는 보내 봐야 안다
# (제목의 한글, click 주소, priority 형식).
# Windows 는 이 시험으로 못 본다 — 들머리가 PowerShell 로 넘어가고 여기 판정은 jq 로 한다.

set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK="$ROOT/plugins/ntfy-notify/hooks/notify.sh"
SERVER="${NTFY_SERVER:-https://ntfy.sh}"; SERVER="${SERVER%/}"

for c in jq curl; do command -v "$c" >/dev/null 2>&1 || { echo "필요한 명령이 없다: $c"; exit 2; }; done
echo "bash $BASH_VERSION · $(jq --version) · $(uname -s)"

W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
mkdir -p "$W/cfg/sessions"
# /dev/urandom 을 끝없이 tr 에 흘리지 않는다. GitHub Actions 의 macOS 러너에서는 head 가 끝나도 tr 이 멈추지 않아
# 이 줄에서 시험이 10분 동안 걸려 있었다(2026-12-09). 읽을 양을 정해 두면 어떤 환경에서도 끝난다.
TOPIC="cc-test-$(head -c 1024 /dev/urandom | LC_ALL=C tr -dc 'a-z0-9' | head -c 24)"
LOG="$W/hook.log"; : >"$LOG"
BRIDGED="11111111-2222-3333-4444-555555555555"
PLAIN="99999999-0000-0000-0000-000000000000"
jq -n --arg s "$BRIDGED" '{pid:1, sessionId:$s, bridgeSessionId:"session_TEST BRIDGE"}' >"$W/cfg/sessions/1.json"
jq -n --arg s "$PLAIN"   '{pid:2, sessionId:$s}' >"$W/cfg/sessions/2.json"
echo 'not json' >"$W/cfg/sessions/3.json"   # 깨진 파일이 섞여 있어도 넘어가야 한다

# 대화 기록에서 마지막 답변을 찾는 길(훅 입력에 last_assistant_message 가 없을 때)
{
  jq -cn '{type:"user", message:{content:[{type:"text", text:"질문"}]}}'
  jq -cn '{type:"assistant", message:{content:[{type:"text", text:"첫 답변"}]}}'
  jq -cn '{type:"assistant", message:{content:[{type:"tool_use", name:"Bash"}]}}'
  jq -cn '{type:"assistant", message:{content:[{type:"text", text:"기록에서 찾은 마지막 답변"}]}}'
  echo 'broken line {'
  jq -cn '{type:"user", message:{content:[{type:"tool_result"}]}}'
} >"$W/transcript.jsonl"

# run <옵션 환경변수...> -- <훅 입력 JSON>
run() {
  local envs=()
  while [ "$1" != "--" ]; do envs+=("$1"); shift; done; shift
  printf '%s' "$1" | env -u NTFY_TOPIC -u NTFY_SERVER \
    CLAUDE_CONFIG_DIR="$W/cfg" NTFY_NOTIFY_LOG="$LOG" CLAUDE_PLUGIN_OPTION_SERVER="$SERVER/" \
    ${envs[@]+"${envs[@]}"} bash "$HOOK"
  local rc=$?
  [ $rc -eq 0 ] || { echo "  훅이 0 이 아닌 값으로 끝났다: $rc"; FAILS=$((FAILS+1)); }
}
FAILS=0
T="CLAUDE_PLUGIN_OPTION_TOPIC=$TOPIC"
FENCE='```'

run "$T" -- "$(jq -cn --arg s "$BRIDGED" --arg f "$FENCE" '{hook_event_name:"Stop", session_id:$s, cwd:"C:\\work\\case1",
  last_assistant_message:("**끝났어요.** 파일 `a.txt` 를 고쳤습니다.\n" + $f + "js\nconsole.log(1)\n" + $f + "\n한글 본문 확인")}')"
run "$T" CLAUDE_PLUGIN_OPTION_BODY_MAX=20 -- "$(jq -cn --arg s "$PLAIN" '{hook_event_name:"Notification", notification_type:"permission_prompt",
  session_id:$s, cwd:"/home/me/case2 한글", message:"Claude needs your permission to use Bash and this is long"}')"
run -- "$(jq -cn '{hook_event_name:"Stop", session_id:"x", cwd:"/tmp/case3"}')"                       # 토픽 없음
run "$T" -- "$(jq -cn --arg tp "$W/transcript.jsonl" '{hook_event_name:"Stop", session_id:"x", cwd:"/tmp/case4", transcript_path:$tp}')"
run "$T" CLAUDE_PLUGIN_OPTION_BODY_MAX=0 -- "$(jq -cn '{hook_event_name:"Stop", session_id:"x", cwd:"/tmp/case5", last_assistant_message:"보내면 안 되는 내용"}')"
run "$T" CLAUDE_PLUGIN_OPTION_BODY_MAX=abc -- "$(jq -cn '{hook_event_name:"Notification", notification_type:"elicitation_dialog", session_id:"x", cwd:"/tmp/case6", message:"입력이 필요해요"}')"
run "$T" -- 'not json at all'                                                                          # 깨진 입력

echo "--- 훅 기록 ---"; cat "$LOG"
# ntfy.sh 는 방금 받은 알림이 조회에 1~2초 늦게 잡힌다(마지막 한 건이 빠진 채 판정이 틀린 적이 있다).
# 보낸 6건이 다 보일 때까지 몇 번 다시 묻는다.
MSGS='[]'
for _ in 1 2 3 4 5 6 7 8; do
  MSGS="$(curl -sS -m 20 "$SERVER/$TOPIC/json?poll=1&since=10m" | jq -cs '.')"
  [ "$(printf '%s' "$MSGS" | jq 'length' 2>/dev/null)" = "6" ] && break
  sleep 2
done
echo "--- 서버가 받은 것 ---"; printf '%s' "$MSGS" | jq -c '.[] | {title, message, priority, tags, click}'

# check <이름> <jq 식(참이어야 함)>
check() {
  if printf '%s' "$MSGS" | jq -e "$2" >/dev/null 2>&1; then echo "  ok   $1"
  else echo "  FAIL $1"; FAILS=$((FAILS+1)); fi
}
one() { printf 'def m: [.[] | select(.title | contains("%s"))]; (m | length == 1) and (m[0] | %s)' "$1" "$2"; }

echo "--- 판정 ---"
check "1 작업 끝: 제목 · 프로젝트 이름(Windows 경로)" "$(one 'case1' '.title == "[작업 끝] Claude Code · case1"')"
check "1 본문: 마크다운 기호 제거, 코드 블록은 [코드]"  "$(one 'case1' '.message == "끝났어요. 파일 a.txt 를 고쳤습니다.\n[코드]\n한글 본문 확인"')"
check "1 누르면 갈 주소(ID 는 주소용으로 바꿔 넣음)"     "$(one 'case1' '.click == "https://claude.ai/code/session_TEST%20BRIDGE"')"
check "2 권한 요청: 제목 · 우선순위 4 · 종 표시"         "$(one 'case2' '.title == "[권한 요청] Claude Code · case2 한글" and .priority == 4 and .tags == ["bell"]')"
check "2 본문 20자에서 자르고 … 붙임"                    "$(one 'case2' '.message == "Claude needs your pe…"')"
check "2 원격 제어 꺼진 세션은 주소 없음"                "$(one 'case2' '.click == null')"
check "3 토픽 없으면 안 보냄"                            '[.[] | select(.title | contains("case3"))] | length == 0'
check "4 대화 기록에서 마지막 답변을 찾음"               "$(one 'case4' '.message == "기록에서 찾은 마지막 답변"')"
check "5 본문 길이 0 이면 답변을 싣지 않음"              "$(one 'case5' '.message == "작업이 끝났어요."')"
check "6 입력 요청: 제목 · 본문 길이 값이 이상하면 기본값" "$(one 'case6' '.title == "[입력 필요] Claude Code · case6" and .message == "입력이 필요해요" and .priority == 4')"
check "7 깨진 입력도 알림은 감(프로젝트 이름 없이)"      '[.[] | select(.title == "[작업 끝] Claude Code")] | length == 1'
if grep -q 'skip: no topic' "$LOG"; then echo "  ok   3 기록에 skip: no topic"; else echo "  FAIL 3 기록에 skip: no topic"; FAILS=$((FAILS+1)); fi
n="$(grep -c 'http=200' "$LOG")"
if [ "$n" -eq 6 ]; then echo "  ok   기록에 http=200 이 6줄"; else echo "  FAIL 기록에 http=200 이 6줄 (실제 $n)"; FAILS=$((FAILS+1)); fi

if [ "$FAILS" -eq 0 ]; then echo "전부 통과"; else echo "실패 $FAILS 건"; exit 1; fi
