# Telegraph — Telegram for the iPad 2 (iOS 9)

A thin UIKit client for the jailbroken iPad 2 / iPhone 4S (iOS 9.3.5, armv7),
built with Theos. It does **not** speak MTProto — that happens on the server, in
[`tg-relay`](../tg-relay). This app just talks token-gated JSON to the relay:
browse a channel, **check a file's format**, download it to the iPad, and play it
locally. The reason it exists is downloading — grab one movie or episode and
watch it on the plane, off the network.

It's the same shape and the same build rails as the glass-music iOS 9 port.

## What it does (v1)

- **Chats** — your dialog list (`/dialogs`), tap through to a chat.
- **Files** — the downloadable documents in a chat (`/files`), each with a
  filename-based codec hint badge (`x264` teal / `x265` amber).
- **Tap a file → it probes the real codec first** (`/probe`, reads the actual
  bytes server-side) and tells you plainly: *this should play*, *your iPad can't
  play this (it's HEVC)*, or *couldn't read the format* — then you decide.
- **Download** runs in a background session, so you can lock the iPad and it
  keeps going. Progress shows on the **Downloads** tab.
- **Play** — tap a downloaded file; it opens in the native player, no network.
- **Send** — a minimal composer (the Compose button in a chat) sends a text
  message (`/send`). This is deliberately minimal for v1 — there's no
  bubble-by-bubble conversation view yet; downloading was the point.

## Build it

This is a Theos project. It builds on GitHub Actions exactly like glass-music:

1. Put this directory in a GitHub repo and push.
2. The `build` workflow (`.github/workflows/build.yml`) runs on `ubuntu-22.04`,
   installs Theos, and builds the armv7 `.deb`.
3. Download the **Telegraph** artifact from the run, copy the `.deb` to the iPad,
   and install it (`dpkg -i`, or through Filza / Sileo).

## First run

- The **Connect** screen is pre-filled with the relay address
  (`https://glassstream.duckdns.org/tg`).
- Paste the relay token once; it's remembered after that.
- It checks `/health` before accepting, so a bad address or token tells you
  immediately instead of failing later.

## Known caveats (honest state)

- **Not yet compiled.** It's written to match the known-good glass-music rails
  and scanned for iOS-9 API violations, but the first real compile is CI and the
  first real run is the device. Expect a nit or two to shake out there.
- **Placeholder icons** — currently the glass-music app icons, as a stand-in.
  Swap `Resources/Icon-*.png` for Telegram-ish ones later.
- **The token is entered by hand, not baked in.** That keeps the secret out of
  the repo. If you keep the repo private and want it pre-filled, that's a
  one-line change.
- **A5 codec wall** — the iPad 2 plays H.264 (and baseline MPEG-4) up to ~1080
  lines. HEVC / x265 / 10-bit / 4K will download if you insist, but won't play.
  The probe is there precisely to warn you before you spend the bandwidth.
