# Claude Code 훅(Stop / Notification) → ntfy 푸시 + Windows 토스트. Windows 용 (macOS · Linux 는 claude-notify.sh).
# 저장 형식: UTF-8 with BOM. Windows PowerShell 5.1 은 BOM 없는 .ps1 의 한글을 깨뜨린다 — 편집기로 고친 뒤 BOM 이 남았는지 본다.
# 훅이 실패해도 Claude 를 막으면 안 되므로 전부 try/catch 로 감싸고 exit 0 으로 끝낸다.

$ErrorActionPreference = 'Continue'

# ---- 설정 ----
# 플러그인 설정값은 Claude Code 가 CLAUDE_PLUGIN_OPTION_<이름> 환경변수로 넘겨 준다.
function Get-Opt([string]$name, [string]$default) {
    $v = [Environment]::GetEnvironmentVariable("CLAUDE_PLUGIN_OPTION_$name")
    if ([string]::IsNullOrWhiteSpace($v)) { return $default }
    return $v.Trim()
}
# NTFY_TOPIC · NTFY_SERVER 환경변수가 있으면 그게 우선이다(셸에서 잠깐 바꿔 시험할 때 쓴다).
$NtfyTopic = $env:NTFY_TOPIC
if ([string]::IsNullOrWhiteSpace($NtfyTopic)) { $NtfyTopic = Get-Opt 'TOPIC' '' }
$NtfyTopic = ([string]$NtfyTopic).Trim()
$NtfyServer = $env:NTFY_SERVER
if ([string]::IsNullOrWhiteSpace($NtfyServer)) { $NtfyServer = Get-Opt 'SERVER' 'https://ntfy.sh' }
$NtfyServer = $NtfyServer.Trim().TrimEnd('/')
$BodyMax = 400
try { $BodyMax = [int](Get-Opt 'BODY_MAX' '400') } catch { $BodyMax = 400 }
$ShowToast = (Get-Opt 'TOAST' 'true') -notmatch '^(false|0|no|off)$'
$ToastOpens = Get-Opt 'TOAST_OPENS' 'desktop'   # desktop = Claude Desktop 앱, browser = 브라우저, none = 열지 않음

# 「알림이 안 와요」를 따질 때 쓰는 기록. NTFY_NOTIFY_LOG 에 파일 경로를 주면 한 줄씩 남긴다.
# 토픽 · 본문은 적지 않는다(토픽은 비밀번호나 다름없다).
function Write-NotifyLog([string]$text) {
    if (-not $env:NTFY_NOTIFY_LOG) { return }
    try {
        $line = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss') + ' ps1 ' + $text + "`n"
        [IO.File]::AppendAllText($env:NTFY_NOTIFY_LOG, $line, (New-Object System.Text.UTF8Encoding $false))
    } catch { }
}

# ---- 훅 입력(JSON) 읽기. Claude Code 는 UTF-8 로 보내는데 콘솔 기본값은 그렇지 않아서 바꿔 준다 ----
$hook = $null
try {
    [Console]::InputEncoding = New-Object System.Text.UTF8Encoding $false
    $raw = [Console]::In.ReadToEnd()
    # 손으로 시험할 때 PowerShell 이 앞에 BOM 을 붙여 보내는 일이 있다. 붙어 있으면 JSON 으로 못 읽는다.
    $raw = $raw.TrimStart([char]0xFEFF)
    $hook = $raw | ConvertFrom-Json
} catch { $hook = $null }

# 토픽이 없으면 아직 설정 전이다. 토스트도 띄우지 않는다 — 설치만 하고 설정을 안 한 사람에게
# 갑자기 PC 알림이 뜨기 시작하면 무엇이 띄우는지 알기 어렵다.
# 대신 치른 값: ntfy 없이 PC 토스트만 쓰는 길은 없다.
if (-not $NtfyTopic) { Write-NotifyLog 'skip: no topic'; exit 0 }

$project = ''
if ($hook -and $hook.cwd) { $project = Split-Path $hook.cwd -Leaf }
$hookEvent = ''
if ($hook) { $hookEvent = [string]$hook.hook_event_name }

# ---- 알림을 눌렀을 때 갈 주소 ----
# 원격 제어(Remote Control)가 켜진 세션은 ~/.claude/sessions/<pid>.json 에 bridgeSessionId 가 적힌다.
# 그 ID 로 https://claude.ai/code/<ID> 를 열면 폰의 Claude 앱이나 브라우저에서 그 대화가 열린다.
# 원격 제어가 꺼진 세션은 ID 가 없어서 주소 없이 알림만 간다.
# 훅 입력에는 이 ID 가 없어서 파일을 뒤진다. 플러그인 폴더는 ~/.claude 밖일 수 있으므로
# 스크립트 위치가 아니라 Claude 설정 폴더에서 찾는다.
$clickUrl = ''   # ntfy 용
$toastUrl = ''   # Windows 토스트 용
try {
    $sid = ''
    if ($hook) { $sid = [string]$hook.session_id }
    $claudeDir = $env:CLAUDE_CONFIG_DIR
    if ([string]::IsNullOrWhiteSpace($claudeDir)) { $claudeDir = Join-Path $env:USERPROFILE '.claude' }
    $sessDir = Join-Path $claudeDir 'sessions'
    if ($sid -and (Test-Path $sessDir)) {
        foreach ($f in Get-ChildItem $sessDir -Filter '*.json') {
            $s = $null
            try { $s = Get-Content $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json } catch { continue }
            if ($s -and $s.sessionId -eq $sid -and $s.bridgeSessionId) {
                $bridge = [uri]::EscapeDataString([string]$s.bridgeSessionId)
                $clickUrl = "https://claude.ai/code/$bridge"
                # claude:// 는 Claude Desktop 앱이 받는 주소다. 브라우저를 거치지 않고 앱 창이 바로 뜬다.
                if ($ToastOpens -eq 'desktop') { $toastUrl = "claude://claude.ai/code/$bridge" }
                elseif ($ToastOpens -eq 'browser') { $toastUrl = $clickUrl }
                break
            }
        }
    }
} catch { }

# ---- 제목과 본문 ----
$title = 'Claude Code'
if ($project) { $title = "Claude Code · $project" }
$body = ''
$priority = 3   # ntfy 기본값
$tag = 'robot'

if ($hookEvent -eq 'Notification') {
    $body = [string]$hook.message
    $tag = 'bell'
    switch ([string]$hook.notification_type) {
        'permission_prompt'  { $title = "[권한 요청] $title"; $priority = 4 }
        'elicitation_dialog' { $title = "[입력 필요] $title"; $priority = 4 }
        'idle_prompt'        { $title = "[대기 중] $title" }
        default              { if ($hook.title) { $title = "[$($hook.title)] $title" } }
    }
} else {
    $title = "[작업 끝] $title"
    if ($BodyMax -gt 0) {
        # 마지막 답변을 요약으로 쓴다. 훅 입력에 있으면 그것을, 없으면 대화 기록(jsonl)에서 찾는다.
        if ($hook -and $hook.last_assistant_message) { $body = [string]$hook.last_assistant_message }
        if (-not $body) {
            try {
                $tp = [string]$hook.transcript_path
                if ($tp -and (Test-Path $tp)) {
                    $lines = Get-Content $tp -Tail 400 -Encoding UTF8
                    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
                        $l = $lines[$i]
                        if ($l -notmatch '"type"\s*:\s*"assistant"') { continue }
                        $o = $null
                        try { $o = $l | ConvertFrom-Json } catch { continue }
                        if (-not $o.message -or -not $o.message.content) { continue }
                        $texts = @($o.message.content | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text })
                        if ($texts.Count -gt 0) { $body = ($texts -join "`n"); break }
                    }
                }
            } catch { }
        }
    }
    if (-not $body) { $body = '작업이 끝났어요.' }
}

# 마크다운 기호를 걷어내고 길이를 줄인다
$body = ($body -replace '```[\s\S]*?```', '[코드]') -replace '[*_`#>]', ''
$body = $body.Trim()
if ($BodyMax -gt 0 -and $body.Length -gt $BodyMax) { $body = $body.Substring(0, $BodyMax) + '…' }

# ---- 1) Windows 토스트 ----
$toastResult = 'off'
if ($ShowToast) {
    try {
        [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
        [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
        $xml = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
        $nodes = $xml.GetElementsByTagName('text')
        $nodes.Item(0).AppendChild($xml.CreateTextNode($title)) | Out-Null
        $nodes.Item(1).AppendChild($xml.CreateTextNode($body)) | Out-Null
        if ($toastUrl) {
            try {
                # 토스트를 누르면 Windows 가 launch 의 주소를 그 주소를 맡은 앱으로 연다.
                $xml.DocumentElement.SetAttribute('activationType', 'protocol')
                $xml.DocumentElement.SetAttribute('launch', $toastUrl)
            } catch { }
        }
        $toast = [Windows.UI.Notifications.ToastNotification]::new($xml)
        # 토스트는 등록된 앱 ID 가 있어야 뜬다. 모듈 설치 없이 돌리려고 PowerShell 의 ID 를 빌려 쓴다.
        $appId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId).Show($toast)
        $toastResult = 'shown'
    } catch { $toastResult = 'fail' }
}

# ---- 2) ntfy ----
$ntfyResult = 'fail'
if ($NtfyTopic) {
    try {
        # 제목에 한글이 들어가므로 RFC 2047 로 감싼다(ntfy 가 지원한다). 본문은 UTF-8 바이트로 보낸다.
        $encTitle = '=?UTF-8?B?' + [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($title)) + '?='
        $headers = @{ 'Title' = $encTitle; 'Priority' = "$priority"; 'Tags' = $tag }
        if ($clickUrl) { $headers['Click'] = $clickUrl }
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
        Invoke-RestMethod -Uri "$NtfyServer/$NtfyTopic" -Method Post -Body $bytes `
            -ContentType 'text/plain; charset=utf-8' -Headers $headers -TimeoutSec 10 | Out-Null
        $ntfyResult = 'ok'
    } catch { $ntfyResult = 'fail' }
}

$clickFlag = 'no'
if ($clickUrl) { $clickFlag = 'yes' }
Write-NotifyLog "event=$hookEvent click=$clickFlag toast=$toastResult ntfy=$ntfyResult"
exit 0
