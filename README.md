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
2. On the host: `bash setup.sh <user>@<secondary>.local` (for example `bash setup.sh user@My-iMac.local`). Use the `.local` name, not an IP address.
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

MIT. See [LICENSE](LICENSE).

## Optional Luna CPU watchdog

On the host, Luna Display 5.3.9 once used a full core while its USB listener
repeatedly checked for events. Relaunching cleared it. The listener also exists
in 5.3.10. The trigger and whether it can recur after updating are unknown.

To opt in, run the following from this repo on the host after setting up
Hammerspoon. Building the small local helper requires Xcode Command Line Tools.

```sh
bash install-watchdog.sh
```

Choose **Reload Config** in Hammerspoon. The installer backs up your existing
config to `~/.hammerspoon/init.lua.before-watchdog.bak` on first install.
It leaves SSH and the sleep and wake hooks alone. You can rerun it after changes.

Every minute the helper reads CPU counters for Luna and its USB listener.
A graceful restart requires all of the following.

- For at least five consecutive minutes, Luna averages over 75% of one core
  in each interval and its USB listener uses at least 50% of a core.
- Keyboard and mouse input has been idle for at least five minutes. Watching
  a video can count as idle. A restart briefly disconnects the secondary.
- The last restart attempt was at least one hour ago, even across config reloads.

Changing processes or threads, missing samples and long sampling gaps reset
the observation window. If Luna is closed or the listener cannot be identified,
the watchdog leaves it alone. It waits up to 15 seconds for a graceful quit
and never forces termination. It sends a notification and writes the outcome to
`~/Library/Logs/luna-watchdog.log`. It does not verify reconnection on the iMac.

To disable, remove the `lunaWatchdog = dofile(...)` line from
`~/.hammerspoon/init.lua` and reload the config. The files
`~/.hammerspoon/luna-cpu` and `~/.hammerspoon/luna-watchdog.lua` can then be removed.

### Checks

```sh
shellcheck setup.sh install-watchdog.sh
lua tests/watchdog.lua  # Lua 5.4 with a simulated clock and Hammerspoon API
```
