# Agentic Engineering Environment

A reproducible, Windows-native setup for building software with AI coding agents: my terminal, shell,
editor and coding-agent settings in one repository, with a script that installs them on a machine and a
script that shows where a machine has drifted.

## Objectives

- AI-assisted software engineering
- Reusable agent skills
- Multi-agent collaboration
- Parallel development using Git worktrees
- Automated engineering workflows
- Human oversight and quality gates

## The setup at a glance

| Layer | Tool | Config in this repo |
|---|---|---|
| Terminal | [WezTerm](https://wezterm.org/) | `config/wezterm/wezterm.lua` |
| Shell | [PowerShell 7](https://github.com/PowerShell/PowerShell) | `config/powershell/profile.ps1` |
| Prompt | [Starship](https://starship.rs/) | `config/starship/starship.toml` |
| Editor | [Neovim](https://neovim.io/) | `config/nvim/init.lua`, `lazy-lock.json` |
| Coding agents | [Claude Code](https://www.anthropic.com/claude-code), [Codex](https://github.com/openai/codex) | `agents/` |
| Agent rules | one `AGENTS.md` for both agents | `agents/AGENTS.md` |
| Agent skills | shared by both agents | `skills/` |
| Agent terminals | [Herdr](https://herdr.dev/) (runs several agents in visible tabs) | `config/herdr/config.toml` |
| Token saver | [RTK](https://github.com/rtk-ai/rtk) (compacts shell output for agents) | `agents/*/RTK.md` |
| Python | [uv](https://docs.astral.sh/uv/) | none |

## Install on a new machine

**1. Install the tools** (PowerShell, as yourself):

```powershell
winget install Microsoft.PowerShell wez.wezterm Starship.Starship Neovim.Neovim Git.Git astral-sh.uv
```

Then, from their own sites: a [Nerd Font](https://www.nerdfonts.com/) ("Hack Nerd Font"), Claude Code, Codex,
Herdr and RTK (links in the table above). Sign in to Claude Code and Codex once each.

**2. Get this repository:**

```powershell
git clone https://github.com/vonbv25/agentic-environment.git $HOME\Projects\agentic-environment
cd $HOME\Projects\agentic-environment
```

**3. Install the configuration:**

```powershell
./scripts/install.ps1 -DryRun   # see what would change
./scripts/install.ps1           # do it; every replaced file is backed up first
```

Open a new WezTerm window to pick everything up.

## Day to day

```powershell
./scripts/check.ps1                       # where this machine differs from the repo (changes nothing)
./scripts/check.ps1 -Diff                 # ... and the changed lines
./scripts/install.ps1 -Only claude,codex  # install one or more groups:
                                          # terminal, shell, editor, claude, codex, skills
```

- **Change a setting:** edit it in the repo, run `install.ps1`, commit.
- **An app changed its own settings** (for example Claude Code's `/config`): `check.ps1 -Diff` shows the
  change; copy it into the repo and commit.
- **Undo an install:** each install saves the files it replaced in
  `~/.agentic-environment-backups/<timestamp>/`; copy them back.
- Files are **copied, not linked**, so no Windows Developer Mode or admin rights are needed.
- **Practice run:** set `$env:AGENTIC_ENV_HOME` to an empty folder and the scripts treat it as the home
  folder, leaving the real one alone.
- **Ask an agent:** the `env-sync` skill (in `skills/`) teaches Claude Code and Codex to do all of this,
  working out for each file whether the machine or the repo has the change you meant.

## What each part does

### Terminal: WezTerm

PowerShell 7 by default, Dracula colours, Hack Nerd Font at 14pt, slightly transparent window, tab bar at
the top. Installed to `~/.wezterm.lua`.

### Shell: PowerShell profile and Starship

- Starship prompt: directory, git branch and status, and how long the last command took when over 0.5 s.
- Inline suggestions from history; **Ctrl+F** accepts one.
- Git shortcuts: `gs` status, `ga` add all, `gc "message"` commit, `gp` push, `gl` pull, `gd` diff,
  `gb` branch, `gco` checkout, `gmain` switch to main, `..` up one folder.
- `constellary` and `factory` run the Constellary CLI (my multi-agent orchestrator) from any folder.

### Agent terminals: Herdr

Installed to `%APPDATA%\herdr\config.toml`: Catppuccin theme, PowerShell 7 in new panes, mouse on, a
26-column sidebar, and confirmation before closing. Keys use the **Ctrl+B** prefix:

| Keys | Does |
|---|---|
| Ctrl+B c / Ctrl+B Shift+X | New tab / close tab |
| Ctrl+B v / Ctrl+B - | Split vertically / horizontally |
| Ctrl+B arrows | Move between panes |
| Ctrl+B x | Close pane |
| Ctrl+B w | Pick a workspace |

Only the settings file is managed; Herdr's logs, sockets and saved sessions in the same folder are not.

### Editor: Neovim

Dracula theme, plugins through lazy.nvim (Telescope, Neo-tree, Oil, which-key, lualine, gitsigns), a Python
setup (Mason installs basedpyright and ruff; blink.cmp completion; conform formats with ruff on save; the
project's `.venv` is picked up), and Visual Studio style keys. Press Space and wait to see the rest:

| Keys | Does |
|---|---|
| Ctrl+P, Ctrl+T, Ctrl+, | Find files |
| Ctrl+Shift+F | Search the project |
| Ctrl+F | Find in the current file |
| Ctrl+S / Ctrl+Shift+S | Save / save all |
| Space e, Ctrl+Alt+L | Project tree (Neo-tree sidebar) |
| - | Edit the current folder as text (Oil) |
| Space bd | Close buffer |
| F12, gd / Shift+F12 | Go to definition / find references |
| F2 / Space ca | Rename symbol / code action |
| Space fs / Space fd | Symbols in file / diagnostics |
| Alt+Left / Alt+Right | Previous / next buffer |
| Ctrl+G | Go to line |
| Ctrl+Z / Ctrl+Y | Undo / redo |
| Space gg | Lazygit in its own tab |

### Coding agents

| Repo file | Installed to | Notes |
|---|---|---|
| `agents/AGENTS.md` | `~/.claude/AGENTS.md`, and the top of `~/.codex/AGENTS.md` | My rules, read by every agent in every project |
| `agents/claude/CLAUDE.md` | `~/.claude/CLAUDE.md` | Loads `AGENTS.md` and `RTK.md` |
| `agents/claude/settings.json` | `~/.claude/settings.json` | Hooks (RTK, Herdr agent state), effort, auto-compact |
| `agents/claude/RTK.md` | `~/.claude/RTK.md` | |
| `agents/codex/RTK.md` | `~/.codex/RTK.md`, and the end of `~/.codex/AGENTS.md` | Codex gets the text itself, not an `@` import |
| `agents/codex/hooks.json` | `~/.codex/hooks.json` | Herdr agent state on session start |
| `agents/codex/config.base.toml` | merged into `~/.codex/config.toml` | See below |

**The rules (`agents/AGENTS.md`)** cover: ask before anything destructive or global; commit only when asked
and stage files by name; never commit secrets; read the project's own instructions first; one change at a
time with tests; report plainly with evidence; Windows and uv notes. A project's own `AGENTS.md` or
`CLAUDE.md` adds to them and wins where they conflict.

**Codex `config.toml` is merged, not replaced.** The repo's top-level settings (model, reasoning effort,
service tier) and its `[windows]` and `[plugins.*]` tables win. Everything specific to the machine stays as
it is: `notify`, `[marketplaces.*]`, and the trusted `[projects.*]` folders.

### Skills

Put a skill in `skills/<name>/SKILL.md` and `install.ps1` gives it to both Claude Code
(`~/.claude/skills/<name>`) and Codex (`~/.codex/skills/<name>`). See `skills/README.md`.

## Never in this repository

- Credentials and tokens (`~/.claude/.credentials.json`, `~/.codex/auth.json`), chat histories, sessions,
  logs and databases. `.gitignore` blocks the usual names as a second line of defence.
- Files Herdr manages (`~/.claude/hooks/herdr-agent-state.ps1`, `~/.codex/herdr-agent-state.ps1`);
  reinstalling Herdr's integration rewrites them.
- Codex's `rules/default.rules` (command approvals Codex records as you work) and skills synced from claude.ai.

## Layout

```
agents/
  AGENTS.md                 my rules for every agent
  claude/                   CLAUDE.md, RTK.md, settings.json
  codex/                    RTK.md, hooks.json, config.base.toml
config/
  herdr/  nvim/  powershell/  starship/  wezterm/
skills/                     my own skills, for both agents
scripts/
  install.ps1               install (backs up first; -DryRun, -Only)
  check.ps1                 show drift (-Diff, -Only)
  lib.ps1                   the list of managed files, shared by both
```
