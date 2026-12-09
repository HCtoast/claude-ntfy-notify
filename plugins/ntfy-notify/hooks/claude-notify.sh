#!/usr/bin/env bash
# Claude Code 훅(Stop / Notification) → ntfy 푸시. macOS · Linux 용 (Windows 는 claude-notify.ps1).
# 필요한 것: bash, curl, jq. 하나라도 없으면 조용히 끝난다.
# 훅이 실패해도 Claude 를 막으면 안 되므로 어떤 경우에도 exit 0 으로 끝낸다.

# ---- 설정 ----
# 플러그인 설정값은 Claude Code 가 CLAUDE_PLUGIN_OPTION_<이름> 환경변수로 넘겨 준다.
# NTFY_TOPIC · NTFY_SERVER 환경변수가 있으면 그게 우선이다(셸에서 잠깐 바꿔 시험할 때 쓴다).
TOPIC="$(printf '%s' "${NTFY_TOPIC:-${CLAUDE_PLUGIN_OPTION_TOPIC:-}}" | tr -d '[:space:]')"
NTFY_SERVER="${NTFY_SERVER:-${CLAUDE_PLUGIN_OPTION_SERVER:-https://ntfy.sh}}"
NTFY_SERVER="${NTFY_SERVER%/}"
BODY_MAX="${CLAUDE_PLUGIN_OPTION_BODY_MAX:-400}"
case "$BODY_MAX" in ''|*[!0-9]*) BODY_MAX=400 ;; esac

# 「알림이 안 와요」를 따질 때 쓰는 기록. NTFY_NOTIFY_LOG 에 파일 경로를 주면 한 줄씩 남긴다.
# 토픽 · 본문은 적지 않는다(토픽은 비밀번호나 다름없다).
log() { [ -n "${NTFY_NOTIFY_LOG:-}" ] && printf '%s sh %s\n' "$(date '+%Y-%m-%dT%H:%M:%S')" "$1" >>"$NTFY_NOTIFY_LOG" 2>/dev/null; }

input="$(cat)"
[ -z "$TOPIC" ] && { log "skip: no topic"; exit 0; }
command -v jq >/dev/null 2>&1 || { log "skip: jq not found"; exit 0; }
command -v curl >/dev/null 2>&1 || { log "skip: curl not found"; exit 0; }

# ---- 훅 입력(JSON) 읽기 ----
get() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null; }
event="$(get .hook_event_name)"
sid="$(get .session_id)"
cwd="$(get .cwd)"
project="${cwd##*[/\\]}"

# ---- 알림을 눌렀을 때 갈 주소 ----
# 원격 제어(Remote Control)가 켜진 세션은 ~/.claude/sessions/<pid>.json 에 bridgeSessionId 가 적힌다.
# 그 ID 로 https://claude.ai/code/<ID> 를 열면 폰의 Claude 앱이나 브라우저에서 그 대화가 열린다.
# 원격 제어가 꺼진 세션은 ID 가 없어서 주소 없이 알림만 간다.
# 훅 입력에는 이 ID 가 없어서 파일을 뒤진다. 플러그인 폴더는 ~/.claude 밖일 수 있으므로
# 스크립트 위치가 아니라 Claude 설정 폴더에서 찾는다.
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
click=""
if [ -n "$sid" ] && [ -d "$CLAUDE_DIR/sessions" ]; then
  for f in "$CLAUDE_DIR"/sessions/*.json; do
    [ -f "$f" ] || continue
    bridge="$(jq -r --arg sid "$sid" 'select(.sessionId == $sid) | .bridgeSessionId // empty' "$f" 2>/dev/null)"
    if [ -n "$bridge" ]; then
      click="https://claude.ai/code/$(jq -rn --arg b "$bridge" '$b | @uri')"
      break
    fi
  done
fi

# ---- 제목과 본문 ----
title="Claude Code${project:+ · $project}"
priority=3   # ntfy 기본값
tag=robot
body=""

if [ "$event" = "Notification" ]; then
  body="$(get .message)"
  tag=bell
  case "$(get .notification_type)" in
    permission_prompt)  title="[권한 요청] $title"; priority=4 ;;
    elicitation_dialog) title="[입력 필요] $title"; priority=4 ;;
    idle_prompt)        title="[대기 중] $title" ;;
  esac
else
  title="[작업 끝] $title"
  if [ "$BODY_MAX" -gt 0 ]; then
    # 마지막 답변을 요약으로 쓴다. 훅 입력에 있으면 그것을, 없으면 대화 기록(jsonl)에서 찾는다.
    body="$(get .last_assistant_message)"
    if [ -z "$body" ]; then
      tp="$(get .transcript_path)"
      if [ -f "$tp" ]; then
        body="$(tail -n 400 "$tp" | jq -nrR '
          [inputs | fromjson? | select(.type == "assistant")
           | [.message.content[]? | select(.type == "text") | .text] | join("\n")
           | select(length > 0)] | last // empty' 2>/dev/null)"
      fi
    fi
  fi
  [ -z "$body" ] && body="작업이 끝났어요."
fi

# ---- ntfy 로 보내기 ----
# JSON 으로 보내면 제목의 한글을 따로 감쌀 필요가 없다. 마크다운 기호를 걷어내고 길이를 줄이는 것도 jq 에서 한다.
payload="$(jq -n \
  --arg topic "$TOPIC" --arg title "$title" --arg message "$body" \
  --arg click "$click" --arg tag "$tag" \
  --argjson priority "$priority" --argjson max "$BODY_MAX" '
  def clean: gsub("```[\\s\\S]*?```"; "[코드]") | gsub("[*_`#>]"; "") | gsub("^\\s+|\\s+$"; "");
  { topic: $topic, title: $title, priority: $priority, tags: [$tag],
    message: ($message | clean | if $max > 0 and length > $max then .[0:$max] + "…" else . end) }
  + (if $click != "" then { click: $click } else {} end)' 2>/dev/null)"

if [ -z "$payload" ]; then log "fail: could not build payload event=$event"; exit 0; fi
code="$(curl -sS -m 10 -o /dev/null -w '%{http_code}' -H 'Content-Type: application/json' -d "$payload" "$NTFY_SERVER" 2>/dev/null)"
log "event=$event click=$([ -n "$click" ] && echo yes || echo no) http=${code:-none}"
exit 0
