# Skills

My own skills, shared by Claude Code and Codex. One folder per skill, each with a `SKILL.md`:

```
skills/
  my-skill/
    SKILL.md          ---  name: my-skill / description: when to use it  ---  then the instructions
    references/...    optional extra files the skill points to
```

`scripts/install.ps1` copies every folder here into `~/.claude/skills/<name>` and `~/.codex/skills/<name>`.
It never touches `~/.claude/skills/synced` (skills synced from claude.ai) or `~/.codex/skills/.system`.
