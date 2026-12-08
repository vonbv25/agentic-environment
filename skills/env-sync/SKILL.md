---
name: env-sync
description: Keep the agentic-environment repository (C:\Users\vonbv\Projects\agentic-environment) and this machine's agent, shell, terminal and editor settings in step. Use it whenever a Claude Code or Codex setting, hook, plugin, permission, AGENTS.md/CLAUDE.md rule or skill is added or changed, whenever the user installs a plugin or runs /config, when they ask to "save this to my dotfiles/environment", "sync my setup", "add this skill for both agents", "install my config", or ask whether the machine and repo match, and before running the repo's install.ps1. Also use it after editing ~/.claude/settings.json, ~/.codex/config.toml, the PowerShell profile, WezTerm, Starship or Neovim configs.
---

# env-sync

The repository `C:\Users\vonbv\Projects\agentic-environment` is the source of truth for this machine's
settings. `scripts/install.ps1` copies the repo onto the machine; `scripts/check.ps1` shows where they
differ. A difference can come from either side, and copying in the wrong direction silently destroys work:
installing over a live `settings.json` removes plugins the user just installed; capturing a stale live file
undoes an edit made in the repo. So the main job of this skill is to work out, file by file, **which side is
newer and meant**, and only then copy.

If the repo is somewhere else, the user will say so, or `$env:AGENTIC_ENV` points to it.

## 1. See the drift

```powershell
cd C:\Users\vonbv\Projects\agentic-environment
git status --short
./scripts/check.ps1 -Diff
```

`check.ps1` prints `same`, `DIFFERS` or `MISSING` per file, with `+ repo` / `- machine` lines.
Uncommitted repo changes from `git status` are a strong sign the repo side is the intended one.

**Trust the check only if it ran cleanly.** If it prints errors, or reports nearly every file as differing
with only `- machine` lines, the scripts themselves are broken and the repo side is coming out empty. Do not
install anything then: an install would overwrite real files with empty ones. Fix the script (or report it)
first, and confirm the check shows a believable, short list of differences.

**How far to go.** A request to "save my setup", "sync" or "make them match" covers every differing file.
A narrow request ("set X", "add this skill") covers only the files it touches: do those, install with `-Only`
for just that group (or the single file), and list the other differences you saw in the report, with the
direction each should go, without changing them.

## 2. Decide the direction for each differing file

| Situation | Direction |
|---|---|
| The user (or an app: `/plugin`, `/config`, Codex trusting a folder) changed the live file | **capture**: machine → repo |
| The repo file was edited (uncommitted change, or a commit newer than the live file's change) | **install**: repo → machine |
| A file is `MISSING` on the machine | **install** |
| Both sides have their own changes | **merge by hand**: keep both, then install |
| You cannot tell | ask the user, showing the diff in a few lines |

Compare modification times (`(Get-Item <path>).LastWriteTime`) with the repo file's last commit
(`git log -1 --format=%ci -- <file>`) when the situation is unclear. Lines that exist only on the machine
(like new `enabledPlugins`) almost always mean capture: nothing in the repo would have removed them.

## 3. Capture: machine → repo

Map the live file to its repo source. Some installed files are built from other files, so never copy them
back as-is:

| Live file | Repo source | How to capture |
|---|---|---|
| `~/.claude/settings.json` | `agents/claude/settings.json` | copy the whole file (it holds no secrets; check anyway). With new `enabledPlugins`, also keep any `extraKnownMarketplaces` entry they come from, so another machine can find them |
| `~/.claude/CLAUDE.md`, `AGENTS.md`, `RTK.md` | `agents/claude/CLAUDE.md`, `agents/AGENTS.md`, `agents/claude/RTK.md` | copy |
| `~/.codex/AGENTS.md` | **generated**: `agents/AGENTS.md` + `agents/codex/RTK.md` | put the change in the right source file |
| `~/.codex/config.toml` | `agents/codex/config.base.toml` | copy only top-level keys and `[windows]` / `[plugins.*]` tables; never `notify`, `[marketplaces.*]` or `[projects.*]` (machine-specific) |
| `~/.codex/hooks.json`, `RTK.md` | `agents/codex/...` | copy |
| `~/.claude/skills/<name>/`, `~/.codex/skills/<name>/` | `skills/<name>/` | copy the folder; then install so the other agent gets it too |
| `~/.wezterm.lua` | `config/wezterm/wezterm.lua` | copy |
| `~/.config/starship.toml` | `config/starship/starship.toml` | copy |
| `Documents/PowerShell/Microsoft.PowerShell_profile.ps1` | `config/powershell/profile.ps1` | copy |
| `%LOCALAPPDATA%/nvim/init.lua`, `lazy-lock.json` | `config/nvim/` | copy. `lazy-lock.json` changes whenever Neovim updates plugins: capture it to keep the new versions |
| `%APPDATA%/herdr/config.toml` | `config/herdr/config.toml` | copy (never the logs, sockets or `session.json` beside it) |

Never bring these into the repo, even if asked casually (explain why and offer an alternative):
credentials and tokens (`~/.claude/.credentials.json`, `~/.codex/auth.json`, anything with a key or token),
chat histories, sessions, logs, caches, databases, `~/.claude/skills/synced/` (synced from claude.ai),
`~/.codex/skills/.system/`, Codex's `rules/default.rules`, and Herdr-managed hook scripts
(`herdr-agent-state.ps1`, rewritten by Herdr's integration).

A new kind of file the repo does not manage yet: add it to `scripts/lib.ps1` (`Get-ManagedItems`), add its
row to the README tables, and add its source file under `agents/` or `config/`.

## 4. Install: repo → machine

```powershell
./scripts/install.ps1 -DryRun            # read the list; nothing may say "update" that you meant to capture
./scripts/install.ps1 -Only claude,codex # or without -Only for everything
```

Run the dry run first and check that every `would update` line is a file you decided to install. Do the
captures before the install, so that a file you meant to capture is already `same` and is not overwritten.
The install backs up every replaced file to `~/.agentic-environment-backups/<timestamp>/`.

Changing global configuration needs the user's go-ahead. Asking to sync, install or save the setting counts
as that go-ahead for the files involved; anything wider (a file they did not mention) gets a one-line
question first.

## 5. Confirm and commit

```powershell
./scripts/check.ps1     # should end with "This machine matches the repository."
```

Then commit in the repo, if the user asked for it or has asked for commits before in this flow:
- Look at `git diff` for anything secret (tokens, keys, passwords, emails, private paths you did not mean
  to publish). Stop and ask if you find one.
- Stage files by explicit path (never `git add .` or `-A`).
- One commit per coherent change, with a message that says what setting changed and why, e.g.
  `Capture plugins installed with /plugin (frontend-design, superpowers, ...)`.
- Follow the commit attribution this session or the user's instructions give; do not add or drop lines on
  a guess about what the rules say. Quote a rule only if you read it.
- Do not push unless the user asks. The repository is the user's dotfiles; pushing publishes them.

## 6. Report

Tell the user, in plain words:
- each file and the direction it went (captured, installed, merged, left alone) and why;
- whether `check.ps1` now reports a match, quoting its last line;
- the commit (hash and message), or that nothing was committed;
- anything you refused to capture and why, and anything that needs their decision.

## Example

The user ran `/plugin` and installed two plugins, then says "save my setup".
`check.ps1 -Diff` shows `DIFFERS claude ~/.claude/settings.json` with `- machine "enabledPlugins": {...}`,
and `MISSING claude ~/.claude/AGENTS.md`. Git shows no uncommitted change to `agents/claude/settings.json`.
→ Capture `settings.json` (the new lines exist only on the machine), then install `AGENTS.md` (missing),
confirm with `check.ps1`, commit `agents/claude/settings.json` with a message naming the plugins, and
report both directions. Installing first would have erased the plugins.
