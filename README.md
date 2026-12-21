# Muse Phone

**iOS 27** · Swift 6 · SwiftUI

Muse Phone lets a vision model operate your iPhone. You type (or dictate) an
instruction, switch to the target app, and the model works from screenshots —
one tap, swipe, typing action, scroll, or wait at a time — until the task is
done or the action limit is reached.

It is a fork of the open-source
[skydive-ios](https://github.com/JuanQuenga/skydive-ios) / cell-use project
(Apache-2.0). The original streamed voice + screen to ChatGPT's Skydive
backend over WebRTC. Muse Phone removes that account login and live-voice
session and instead talks to **any OpenAI-compatible Chat Completions
endpoint with vision input** that you configure.

## API settings

In the app, under **API settings**:

| Setting | Default |
| --- | --- |
| Base URL | `https://api.meta.ai/v1` (Meta Model API) |
| Model | `muse-spark-1.3` |
| API key | yours — stored in the iPhone Keychain |
| Max actions | 20 (1–100) |

Any compatible provider works (Meta Model API, OpenAI, OpenRouter, a local
server, ...). The base URL may be given with or without `/v1`; the app posts
to `{base}/chat/completions` with your instruction, the history of executed
actions, and one screenshot per step, and expects one JSON action back:
`tap`, `swipe`, `type` (up to 32 printable ASCII characters into an already
focused field), `scroll_down`, `scroll_up`, `wait`, or `finish`.

A **Local** mode (scroll, tap a visible label, type text) needs no API key
and keeps screenshots on the phone.

## First session

1. **Connect LocalDevVPN first.** Muse Phone does not create its own VPN
   configuration (so it also runs inside LiveContainer, where app extensions
   cannot). Install the **LocalDevVPN** app, connect it, and keep Wi-Fi on —
   mobile data alone may not work. The phone's developer services are then
   reachable through the loopback tunnel at `10.7.0.1`.
2. **Set up phone control.** Keep the phone upright and allow Local Network
   access. If LocalDevVPN is not connected yet, setup offers a button that
   opens it (`localdevvpn://enable`) and continues automatically once the
   tunnel is up. For first-time pairing, tap **Start pairing**, wait for six
   digits, then open iPhone **Settings → Privacy & Security → Developer
   Mode**, select **Muse Phone**, and enter the code. Keep it private.
3. **Save your API settings** (base URL, model, key, max actions).
4. **Start a task.** Enter an instruction, confirm, and switch to the target
   app within 4 seconds. Return to Muse Phone to stop.

LocalDevVPN's loopback tunnel routes phone-control traffic back to the
iPhone itself; while it is connected it replaces any other active VPN
(including Tailscale). Disconnect it when you are done.

## Privacy and safety

- Screenshots and your instruction go **only** to the endpoint you configure.
  API charges may apply there.
- The agent is instructed to treat on-screen content as untrusted data and
  never to send messages, purchase, submit, delete, change permissions, or
  handle secrets. A delivered tap can still hit the wrong target — supervise
  every run, silence sensitive notifications, and avoid private screens.
- iOS may suspend the app during long background runs, so very long tasks can
  stop early. The action limit is the primary bound.

## Build and install

Requirements:

- A physical iPhone running **iOS 27** with **Developer Mode** enabled,
  prepared once with Xcode on a Mac.
- The **LocalDevVPN** app installed and connected on the iPhone.
- Signing with your own team, or sideloading via LiveContainer — the app has
  no packet-tunnel or Live Activity extension and needs no Network
  Extensions entitlement. The CI build is **unsigned**.
- Xcode 27, Git, Python 3, XcodeGen, ripgrep, and Rust (rustup) to build
  locally.

```sh
git clone https://github.com/hafusun/muse-phone-ios.git
cd muse-phone-ios
cp Config/Local.xcconfig.example Config/Local.xcconfig
# set PROBE_BUNDLE_ID and PROBE_TEAM in Config/Local.xcconfig
bash Scripts/build-macos.sh
open CellUseDemo.xcodeproj
```

Select the **CellUseDemo** scheme and your iPhone in Xcode, then
**Product → Run** to sign and install **Muse Phone**. The default bundle ID
is `com.hafusun.musephone`.

GitHub Actions can also produce an unsigned IPA: run the **Validate cell-use**
workflow manually (`workflow_dispatch`); the `ios-build` job on the Xcode 27
runner uploads `unsigned-cell-use-demo`. You still need to sign it with your
own team (with the Network Extensions entitlement) before installing.

## Attribution and license

Muse Phone is derived from
[JuanQuenga/skydive-ios](https://github.com/JuanQuenga/skydive-ios)
(cell-use, © 2026 Raynan Wuyep and cell-use contributors), used under the
Apache License 2.0. See `LICENSE`, `NOTICE`, and `THIRD_PARTY_NOTICES.md`.
Phone control uses Device Hub iOS (MIT) with a patched idevice library (MIT);
see the notices for details. No ChatGPT/Skydive artwork or trademarks are
used; the icon is original to this fork. This project is not affiliated with
or endorsed by Meta, OpenAI, or Apple.
