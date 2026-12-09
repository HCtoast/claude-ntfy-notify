# claude-ntfy-notify

Claude Code 가 일을 마치면 폰으로 알려 주는 플러그인입니다.

> **[작업 끝] Claude Code · my-app**
> 테스트 12개가 모두 통과했습니다. 바꾼 파일은 login.ts 하나입니다.

폰에는 이렇게 옵니다. 누르면 그 대화가 바로 열립니다.

## 왜 필요한가

긴 작업을 시켜 놓고 자리를 뜨면, 끝났는지 보러 자꾸 돌아오게 됩니다.
돌아와 보니 Claude 가 "이 명령을 실행해도 될까요?" 에서 20분째 기다리고 있던 적도 있을 겁니다.

이 플러그인을 깔아 두면 폰이 대신 알려 줍니다.

- **일이 끝났을 때** — 마지막 답변의 앞부분을 같이 보냅니다.
- **허락이나 입력을 기다릴 때** — 놓치지 않도록 높은 우선순위로 보냅니다.
- **누르면 그 대화로** — 폰의 Claude 앱이나 브라우저에서 바로 이어 갈 수 있습니다.
- **토큰을 쓰지 않습니다** — 알림은 Claude 를 거치지 않고 나갑니다.

알림은 [ntfy](https://ntfy.sh) 로 보냅니다. 가입도 요금도 없는 푸시 알림 서비스입니다.

## 시작하기

**1. 설치합니다.** Claude Code 안에서:

```
/plugin marketplace add HCtoast/claude-ntfy-notify
/plugin install ntfy-notify@claude-ntfy-notify
```

**2. 설정합니다.** 그대로 이어서:

```
/ntfy-notify:setup
```

알림을 받을 주소(토픽)를 만들어 저장하고, 시험 알림까지 보냅니다.

**3. 폰에서 받습니다.** [ntfy 앱](https://ntfy.sh)을 깔고, 방금 만든 토픽 이름으로 구독하면 끝입니다.

Claude Code 를 새로 열면 그때부터 알림이 옵니다.

<details>
<summary>필요한 것</summary>

- **Windows** — [Git for Windows](https://git-scm.com/download/win). Claude Code 를 쓰고 있다면 대개 이미 있습니다.
- **macOS · Linux** — `jq` 와 `curl`. 없으면 `brew install jq` 또는 `sudo apt install jq curl`.

</details>

<details>
<summary>터미널에서 한 줄로 설치하기</summary>

Claude Code 2.1.275 이상이면:

```
claude plugin install ntfy-notify --marketplace HCtoast/claude-ntfy-notify
```

</details>

## 알림을 누르면

그 대화가 열립니다. 다만 그 대화에 **원격 제어(Remote Control)** 가 켜져 있어야 합니다.
대화 안에서 `/remote-control` 을 치면 켜지고, 늘 켜 두려면 설정에 `"remoteControlAtStartup": true` 를 넣습니다.

꺼져 있으면 알림은 오지만 눌러도 아무 데도 가지 않습니다.

Windows 에서는 PC 에도 알림이 뜨고, 그것을 누르면 Claude Desktop 앱에서 그 대화가 열립니다.

## 설정

| 이름 | 기본값 | 뜻 |
|---|---|---|
| `topic` | (없음) | 알림을 받을 ntfy 토픽. 비어 있으면 아무것도 보내지 않습니다 |
| `server` | `https://ntfy.sh` | ntfy 를 직접 띄워 쓴다면 그 주소 |
| `body_max` | `400` | 알림에 싣는 답변 글자 수. `0` 이면 답변을 싣지 않습니다 |
| `toast` | `true` | Windows 에서 PC 알림도 띄울지 |
| `toast_opens` | `desktop` | PC 알림을 누르면 열 곳: `desktop` · `browser` · `none` |

토픽은 `/ntfy-notify:setup` 으로 바꿉니다. 나머지 값은 터미널에서 바꿉니다:

```
printf '%s' '{"body_max":"200"}' | claude plugin configure ntfy-notify@claude-ntfy-notify --values-stdin
```

### 토픽은 비밀번호처럼 다룹니다

ntfy.sh 에서는 토픽 이름을 아는 사람이면 누구나 그 알림을 볼 수 있습니다.
그래서 설정 도우미는 추측하기 어려운 긴 이름을 만듭니다. 남에게 보여 주지 않는 것이 좋습니다.

알림에는 Claude 의 답변 일부가 실립니다. 마음에 걸린다면 `body_max` 를 `0` 으로 두거나 ntfy 를 직접 띄워 쓰면 됩니다.

## 알림이 오지 않을 때

먼저 `/ntfy-notify:setup` 을 다시 불러 시험 알림을 보내 봅니다. 그것이 오면 폰 쪽은 문제가 없습니다.

그래도 오지 않으면 훅이 도는지 확인할 수 있습니다. 환경변수 `NTFY_NOTIFY_LOG` 에 파일 경로를 넣고 Claude Code 를 다시 열면, 알림을 보낼 때마다 그 파일에 한 줄씩 남습니다.

| 파일에 적힌 것 | 볼 곳 |
|---|---|
| 아무 줄도 없음 | 플러그인이 켜져 있는지(`/plugin`). Windows 라면 Git for Windows 가 있는지 |
| `skip: no topic` | 토픽이 저장되지 않았습니다. `/ntfy-notify:setup` |
| `skip: jq not found` | `jq` 를 설치합니다 |
| `ntfy=fail` | 서버 주소나 네트워크 |
| `ntfy=ok` 인데 폰에 오지 않음 | ntfy 앱의 알림 권한, 구독한 토픽 이름 |

알림이 두 번씩 온다면 `settings.json` 에 손으로 달아 둔 알림 훅이 같이 돌고 있는 것입니다. 한쪽을 끕니다.

## 알아 둘 점

- 알림 문구는 한국어입니다(「작업 끝」, 「권한 요청」).
- `claude -p` 처럼 답하자마자 끝나는 실행에서는 알림이 나가기 전에 끊길 수 있습니다.
- Windows 에 Git for Windows 가 없으면 동작하지 않습니다.
- macOS · Linux 는 자동 시험은 통과했지만, 실제로 설치해서 써 본 사람은 아직 없습니다. 써 보고 이상한 점이 있으면 [이슈](https://github.com/HCtoast/claude-ntfy-notify/issues)로 알려 주세요.

## 더 보기

- [만든 기록](docs/NOTES.md) — 왜 이렇게 만들었는지, 해 봤다가 버린 길, 어디까지 시험했는지, 고칠 때 주의할 점
- [MIT 라이선스](LICENSE)
