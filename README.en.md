# Codex Auth Switcher

[繁體中文](README.md) · **English** · [日本語](README.ja.md)

Manage multiple Codex ChatGPT auth profiles on one machine.  
Switch accounts instantly without re-logging in. Works on **Windows**, **Linux**, and **macOS**.

**[Full guide → yazelin.github.io/codex-auth-switcher/en](https://yazelin.github.io/codex-auth-switcher/en/)**

## Quick Install

**Windows PowerShell** — open any PowerShell window and paste:

```powershell
irm https://raw.githubusercontent.com/yazelin/codex-auth-switcher/main/install-oneliner.ps1 | iex
```

**Linux / macOS** — open any bash or zsh terminal and paste:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/yazelin/codex-auth-switcher/main/install-oneliner.sh)
```

The installer clones the repo, wires up your shell profile, and prints a first-time setup guide.

---

Small shell tooling for managing multiple Codex ChatGPT auth identities on one computer while keeping your normal Codex configuration shared.

The design intentionally shares the Codex configuration and reusable local resources:

- `~/.codex/config.toml`
- `~/.codex/hooks.json`
- plugins, skills, memories, and other state

Only `~/.codex/auth.json` is switched between named auth profiles.
Wrapped `codex` runs use the normal Codex home, so multiple sessions on the same active account share `/resume`, session history, sqlite state, skills, and plugins. Account switching is guarded while Codex is active to avoid changing `auth.json` under a running session.

## Platform Support

This repo supports:

- Linux and macOS through bash
- Windows through PowerShell

The behavior and storage format are the same on both platforms. Windows uses PowerShell scripts instead of bash wrappers.

## Layout

Shared Codex state stays where Codex already expects it:

```text
~/.codex/
  auth.json        # currently active auth only
  config.toml      # shared
  hooks.json       # shared
  sessions/        # direct Codex sessions
  history.jsonl    # direct Codex history
  logs_*.sqlite    # direct Codex logs
```

Stored auth profiles live separately.

Linux/macOS:

```text
~/.codex_auth_profiles/
  current
  main/
    auth.json
    .usage
    .limit
  team-a/
    auth.json
    .usage
    .limit
  coworker-1/
    auth.json
    .usage
    .limit
```

Windows:

```text
%USERPROFILE%\.codex_auth_profiles\
  current
  main\
    auth.json
    .usage
    .limit
  team-a\
    auth.json
    .usage
    .limit
  coworker-1\
    auth.json
    .usage
    .limit
```

Profile names are arbitrary. `work`, `personal`, `team-a`, `backup`, or a teammate name are all just labels.

## Install

See **[Quick Install](#quick-install)** above for the one-liner commands.

### Manual Install — Linux / macOS

Clone this repo, then run from the repo root:

```bash
./install.sh
```

Add the printed source line to `~/.bashrc`, usually:

```bash
source "$HOME/.config/codex-auth-switcher/bash.sh"
```

Reload your shell:

```bash
source ~/.bashrc
```

### Manual Install — Windows PowerShell

Clone this repo, then run the installer to append the source line to your profile:

```powershell
.\install.ps1 -UpdateProfile
```

Then reload the profile:

```powershell
. $PROFILE
```

Both shell integrations give you:

- `cx`: profile manager
- `codex`: shell function wrapper that runs Codex through `cx`

The wrapper is required because it launches Codex with the selected profile auth in an isolated temporary `CODEX_HOME`, then saves any refreshed token back after Codex exits.

## Uninstall

Removes the shell wiring (the `cx` / `codex` commands). Your saved accounts are kept by default.

**Linux / macOS**

```bash
# the one-liner installs to ~/.local/share/codex-auth-switcher by default
bash ~/.local/share/codex-auth-switcher/uninstall.sh
# also delete saved accounts:
bash ~/.local/share/codex-auth-switcher/uninstall.sh --purge
```

(If you installed manually, run `bash uninstall.sh` from the repo you cloned.)

**Windows PowerShell**

```powershell
& "$HOME\codex-auth-switcher\uninstall.ps1"
# also delete saved accounts:
& "$HOME\codex-auth-switcher\uninstall.ps1" -Purge
```

The uninstaller removes the `cx` symlink (`~/.local/bin/cx`),
`~/.config/codex-auth-switcher/bash.sh`, and the `# Codex Auth Switcher` block
from your shell profile (a `.cx-bak` backup is written first), but **keeps** the
repo itself and the saved accounts in `~/.codex_auth_profiles`. It prints the
command to delete the repo manually when it finishes; pass `--purge` / `-Purge`
to also delete saved accounts.

## First-Time Setup

If the current machine already has a logged-in Codex account:

Linux/macOS:

```bash
cx import main
cx list
```

Windows:

```powershell
cx import main
cx list
```

To add another auth profile:

```bash
cx login team-a
cx login coworker-1
```

To choose which auth Codex should use:

```bash
cx use team-a
codex
```

## Daily Commands

Linux/macOS and Windows use the same commands:

```bash
cx switch               # interactive profile switcher — kills Codex first
cx switch --live        # refresh usage for all profiles before switching
cx kill                 # kill all active Codex processes
cx list
cx list --live          # refresh usage for all profiles before listing
cx usage                # refresh usage for all profiles
cx usage <name>         # refresh usage for one profile
cx info <name>
cx use <name>
cx remove <name>
cx login <name>
cx ps
cx doctor
cx export profiles.tgz
cx restore profiles.tgz
cx ok <name>
codex
```

`cx list` shows:

```text
CURRENT  PROFILE                  LOGIN      EMAIL                        PLAN       USAGE                            LIMIT
*        main                     ok         ma***@example.com            plus       5h 97% left @06:15 | W 48% left @Sun 05:45 (4m) -
         team-a                   ok         te***@example.com            team       5h 22% left @03:59 | W 59% left @Sun 10:06 (2h) hit until 2026-05-25 17:06
         coworker-1               not-login  -                            -          -                                -
```

`LOGIN` is based on whether that profile has a saved `auth.json`. `EMAIL` and `PLAN` are parsed from the ChatGPT `id_token` when available. `USAGE` shows cached remaining 5-hour and weekly quota; `@` is the local reset time and the final age is when the cache was refreshed. Email and account IDs are masked for terminal display.

Use `cx usage` or `cx list --live` when you want fresh usage. Live refresh sends each selected profile's ChatGPT access token to `https://chatgpt.com/backend-api/wham/usage`, then stores the result in:

```text
~/.codex_auth_profiles/<name>/.usage
```

Plain `cx list` and `cx switch` do not call the network; they display the latest cached `.usage` value if one exists.

`cx info <name>` shows one profile in key-value form:

```text
profile=main
current=yes
login=ok
auth_mode=chatgpt
email=ma***@example.com
plan=plus
account_id=acc_1234...cdef
subscription_expires_at=2026-04-23T05:03:38+00:00
usage=5h 97% left @06:15 | W 48% left @Sun 05:45 (4m)
five_hour_resets_at=2026-05-27 06:15
weekly_resets_at=2026-05-31 05:45
limit=-
profile_dir=/home/me/.codex_auth_profiles/main
```

`cx remove <name>` deletes a saved auth profile directory:

```bash
cx remove old-profile
```

For safety, it refuses to remove the currently active profile. Switch to another profile first:

```bash
cx use main
cx remove old-profile
```

## Limit Tracking

Codex session JSONL files can include `rate_limits` data:

```json
{
  "rate_limits": {
    "primary": { "used_percent": 100.0, "resets_at": 1779700000 },
    "secondary": { "used_percent": 80.0, "resets_at": 1779800000 },
    "rate_limit_reached_type": "primary"
  }
}
```

After each wrapped `codex` run, `cx` scans that run's session file. If usage data is present, it updates the cached `.usage` snapshot. If a rate limit was reached, it writes:

```text
~/.codex_auth_profiles/<name>/.limit
```

The marker stores:

```text
hit_at=1779694300
reset_at=1779700000
type=primary
source=session-scan
label=hit until 2026-05-25 17:06
```

`cx list` automatically clears `.limit` when `now >= reset_at`, so a profile becomes available again the next time you list profiles.

If reset time cannot be detected, the status stays `hit unknown` until you clear it manually:

```bash
cx ok <name>
```

Manual marking is also supported:

```bash
cx limit <name>
cx limit <name> <reset_epoch>
```

## Optional Stop Hook

The `codex` wrapper already scans limits after Codex exits. The optional hook catches normal Codex `Stop` events earlier.

### Linux / macOS Hook

Print the hook command:

```bash
cx hook-command
```

Add it to the `Stop` section of `~/.codex/hooks.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "\"/path/to/codex-auth-switcher/hooks/codex-limit-hook\""
          }
        ]
      }
    ]
  }
}
```

If you already have other `Stop` hooks, add this as another command entry. Do not remove existing hooks unless you intentionally want to.

### Windows Hook

Print the hook command:

```powershell
cx hook-command
```

It will look like:

```text
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\path\to\codex-auth-switcher\hooks\codex-limit-hook.ps1"
```

Add that command to the `Stop` section of `%USERPROFILE%\.codex\hooks.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File \"C:\\path\\to\\codex-auth-switcher\\hooks\\codex-limit-hook.ps1\""
          }
        ]
      }
    ]
  }
}
```

## Concurrency

Wrapped `codex` runs use the shared Codex home. Multiple sessions on the same active profile can run at the same time and see the same `/resume` history.

That means you can open two or three Codex sessions at the same time when they use the same active profile.

`cx use` and `cx login` check for other active Codex processes before changing `~/.codex/auth.json`. `cx switch` intentionally kills active Codex processes before switching the shared active profile.

```bash
cx ps
cx doctor
```

`cx ps` lists detected Codex processes as `active` or `background`. `active` processes block login by default and are killed by `cx switch`. `background` processes such as app-server or IDE helper processes are shown but do not block.

When switching to a different account, cx stops the shared background daemon (`codex app-server daemon`, Codex 0.161+): the terminal codex connects to it by default and it reads auth.json only at startup. The next codex launch restarts it with the new account.

To override the process guard:

```bash
CX_ALLOW_ACTIVE_CODEX=1 cx login <name>
```

PowerShell — set the variable then run the command on the same line with `;`:

```powershell
$env:CX_ALLOW_ACTIVE_CODEX = "1"; cx login <name>
```

Or across two lines if you prefer:

```powershell
$env:CX_ALLOW_ACTIVE_CODEX = "1"
cx login <name>
```

> **PowerShell 5.1 pitfalls** — the following bash-style patterns do not work and will error:
> - `CX_ALLOW_ACTIVE_CODEX=1 cx login <name>` — inline env prefix is not valid PowerShell syntax
> - `set CX_ALLOW_ACTIVE_CODEX=1 && cx login <name>` — `&&` is not supported in PowerShell 5.1
> - `set CX_ALLOW_ACTIVE_CODEX=1 | cx login <name>` — `set` (`Set-Variable`) piped to a command does nothing useful
>
> Always use `$env:VAR = "value"; command` in PowerShell.

## Export And Restore

Profiles can be copied to another machine as a tar.gz archive:

```bash
cx export profiles.tgz
cx restore profiles.tgz
```

PowerShell uses the same commands:

```powershell
cx export profiles.tgz
cx restore profiles.tgz
```

The archive contains auth tokens. Keep it private and delete it when you are done moving profiles.

## Environment

Defaults:

Linux/macOS:

```bash
CX_PROFILES_DIR="$HOME/.codex_auth_profiles"
CX_CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
CX_LIMIT_THRESHOLD=100
```

Windows PowerShell:

```powershell
$env:CX_PROFILES_DIR = "$HOME\.codex_auth_profiles"
$env:CX_CODEX_HOME = "$HOME\.codex"
$env:CX_LIMIT_THRESHOLD = "100"
```

Override the real Codex binary if needed:

```bash
export CX_CODEX_BIN="/path/to/codex"
```

Windows:

```powershell
$env:CX_CODEX_BIN = "C:\path\to\codex.cmd"
```

Use a non-default shared Codex home:

```bash
export CX_CODEX_HOME="$HOME/.codex"
```

Windows:

```powershell
$env:CX_CODEX_HOME = "$HOME\.codex"
```

Allow login while active Codex processes are detected:

```bash
export CX_ALLOW_ACTIVE_CODEX=1
```

Windows:

```powershell
$env:CX_ALLOW_ACTIVE_CODEX = "1"
```

## Safety Notes

This tool does not automatically switch to another account after a limit is reached. It records which profile appears limited and when it should reset, then lets you choose the next profile with `cx use <name>`.

Auth profiles contain tokens. Do not commit `~/.codex_auth_profiles` or any `auth.json` file.

Before switching, cx saves the shared `~/.codex/auth.json` back into the current profile to keep refreshed tokens. It first checks that both files belong to the same workspace and the same user; if they differ (for example after running `codex login` directly), cx skips the save and prints a warning, so the current profile never gets overwritten by another account. To keep that shared login, save it under a new name with `cx import <name>`.

Live usage refresh is opt-in. `cx usage`, `cx list --live`, and `cx switch --live` call a ChatGPT backend endpoint with the selected profile tokens; plain `cx list` and `cx switch` only read local cache.

## Prior Art

See [docs/prior-art.md](docs/prior-art.md) for notes comparing this small wrapper with `Lampese/codex-switcher`.
