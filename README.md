# luna-sleep-sync

Turns a Luna Display secondary Mac's display off and on together with the host Mac's display.

**App type:** cli. No public URL (not a website).

## What it does

Run `setup.sh` on the Luna **host** Mac. It installs:

| Item | Purpose |
| --- | --- |
| `~/.displaysleep` | SSH to the secondary and run `pmset displaysleepnow` |
| `~/.displaywake` | Wake-on-LAN to the secondary's Ethernet and Wi-Fi MACs, then SSH `caffeinate -u -t 5` to turn its display on |
| Hammerspoon watcher in `~/.hammerspoon/init.lua` | Runs the sleep hook 5 s after the host display sleeps (cancelled if it wakes first), and the wake hook when it wakes |
| Hammerspoon login item | Starts the watcher after a restart |

The secondary only turns off its display. It does not sleep, so Luna stays connected. A full sleep cannot be woken reliably over Wi-Fi.

## Setup

1. On the secondary: turn on Remote Login (System Settings → General → Sharing).
2. On the host: `bash setup.sh <user>@<secondary>.local` (for example `bash setup.sh eirik@Eiriks-iMac.local`). Use the `.local` name, not an IP address.
3. Give Hammerspoon Accessibility permission.
4. Test: `pmset displaysleepnow` on the host, wait 30 s, then wake the host.

Run `setup.sh` again at any time. It replaces the earlier install.

## Manual settings on the secondary

`setup.sh` does not do these:

- Screensaver off: `defaults -currentHost write com.apple.screensaver idleTime -int 0`. The secondary gets no local input, so its own screensaver covers the Luna picture.
- Screen lock off: `ssh -t <user>@<secondary>.local 'sysadminctl -screenLock off -password -'`, in the Terminal app. If it is on, the lock screen covers the Luna picture after the display wakes.
- Local Network permission on for Luna Secondary (System Settings → Privacy & Security → Local Network). If Luna logs `No route to host`, turn it off and on.

## Lint

```
shellcheck setup.sh
```

## License

Private. All rights reserved.
