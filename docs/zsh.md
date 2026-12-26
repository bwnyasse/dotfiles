# Zsh (`zsh/`)

Sourced from `~/.zshrc` via `zsh/.myzshrc` after Oh My Zsh (`garyblessington` theme + `git` plugin), split into small focused modules:

- `zsh/.myzshrc` — `PATH`, toolchains, `nvm` lazy-loading, history/FZF, module loader
- `zsh/aliases.zsh` — general, Docker, Git, and iTerm2 snapshot aliases
- `zsh/functions.zsh` — `cdp`, `gcp-use`, `review`, `wtnew`
- `zsh/iterm2.zsh` — iTerm2 Shell Integration, `user.short_path`, `tabtitle`, `tabcolor`, `cl`, `ag`

## Performance & Plugins

- **Fast tab startup (~100 ms)**: `nvm` is lazy-loaded on first `nvm` invocation, keeping Homebrew `node` immediately available and saving ~400 ms per tab.
- **Plugins**: `fzf` is loaded via `~/.fzf.zsh` in `~/.zshrc`; `zsh-autosuggestions` is sourced directly in interactive shells when installed.
- **Deduplicated PATH**: `typeset -U path PATH` prevents duplicate entries across subshells.
- **Toolchains**: FVM (`~/fvm/default/bin`), OpenJDK 17 (`JAVA_HOME`), Python 3.13, DVM, Cargo.
- **Local private overrides**: create `~/.myzshrc.local` for machine-specific secrets or environment variables (ignored by Git).

## Multi-Tab CLI Helpers

| Command | Description |
|---|---|
| `cl [args]` | Launch `claude` (`CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1`), title `<PROJECT>-<MODEL>`, per-project iTerm2 tab color |
| `ag [args]` | Launch `agy`, title `<PROJECT>-<MODEL>`, per-project iTerm2 tab color |
| `tabtitle <name>` | Set the current terminal tab title manually |
| `tabcolor <color\|reset>` | Tint the current iTerm2 tab (`project`, `amber`, `indigo`, `green`, `purple`, `red`, `#RRGGBB`, `reset`) |
| `cdp` | Fuzzy-jump (`fzf`) to any Git repo under `~/gr/` |
| `gcp-use [profile\|default]` | Switch `CLOUDSDK_CONFIG` per tab (`~/.config/gcloud-*`) |
| `wtnew <branch> [base]` | Create a sibling Git worktree (`../<repo>-<branch>`) and `cd` into it |
| `rv [-u] [N\|ref]` | Smart `git-delta` side-by-side review: uncommitted changes + untracked files, or auto-fallback to last commit when clean (`rv 3`, `rv main`, `-u` unified) |
| `iterm-save` / `iterm-restore` | Snapshot & auto-restore active `claude`/`agy` iTerm2 tabs (`--dry-run`, `--in-place`, `--filter`) |
| `iterm-zed [--dry-run\|-a]` | Open all active iTerm2 session folders in a single Zed multi-project workspace |
| `dev-clean` / `dev-audit` / `dev-projects` | Disk & repo maintenance scripts (`docs/maintenance.md`) |
| `zshreload` | Reload `~/.zshrc` in the current tab |
