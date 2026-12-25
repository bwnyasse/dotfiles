# dotfiles

Personal macOS dotfiles for Zsh, multi-context Git profiles, and Ghostty.

## Structure

```text
.
├── Brewfile                         # Curated Homebrew taps, formulae, and casks
├── ghostty/
│   └── config                       # Ghostty config (symlinked to ~/.config/ghostty/config)
├── gitconfig/
│   ├── gitconfig-template           # Directory-based includeIf rules + shared Git defaults
│   ├── ignore                       # Global gitignore (symlinked to ~/.config/git/ignore)
│   ├── gitconfig-github             # GitHub identity + SSH + GPG signing
│   ├── gitconfig-gitlab             # GitLab identity + SSH + GPG signing
│   ├── gitconfig-bitbucket          # Bitbucket identity + SSH
│   ├── gitconfig-bitbucket-oloodi   # Bitbucket Oloodi identity + SSH + GPG signing
│   └── gitconfig-cloud-source       # Google Cloud Source identity + SSH
├── scripts/
│   └── sync.sh                      # Idempotent symlink & configuration check script
├── ssh/
│   └── config                       # SSH client config (symlinked to ~/.ssh/config, mode 600)
└── zsh/
    └── .myzshrc                     # Personal Zsh config (sourced from ~/.zshrc)
```

## Setup & Verification

Preview changes without modifying `$HOME`:

```bash
./scripts/sync.sh --dry-run
```

Apply symlinks and verify shell/Git/Ghostty integration:

```bash
./scripts/sync.sh
```

Check-only mode (returns non-zero if anything is out of sync):

```bash
./scripts/sync.sh --check
```

`scripts/sync.sh` never overwrites `~/.zshrc` or `~/.gitconfig`; it only manages symlinks (backing up any existing non-symlink file first) and verifies that the expected `source` / `[include]` entries are present.

## Zsh (`zsh/.myzshrc`)

Sourced from `~/.zshrc` after Oh My Zsh (`garyblessington` theme + `git` plugin):

- **Fast tab startup**: `nvm` is lazy-loaded on first `nvm` invocation (keeping Homebrew `node` immediately available and cutting ~400 ms per tab).
- **Plugins**: `fzf` is loaded via `~/.fzf.zsh` in `~/.zshrc`; `zsh-autosuggestions` is sourced automatically when installed.
- **Toolchains**: FVM (`~/fvm/default/bin`), OpenJDK 17 (`JAVA_HOME`), Python 3.13, DVM, Cargo, deduplicated `PATH` (`typeset -U path PATH`).
- **Multi-tab CLI helpers**:
  - `cl` / `ag` — launch `claude` / `agy` and automatically title the Ghostty/iTerm2 tab (`claude:<repo>`, `agy:<repo>`).
  - `tabtitle <name>` — set the current tab title manually.
  - `cdp` — fuzzy-jump (`fzf`) to any Git repository under `~/gr/`.
  - `gcp-use [profile|default]` — switch `CLOUDSDK_CONFIG` per tab across `~/.config/gcloud-*` profiles.
  - `wtnew <branch> [base]` — create a sibling Git worktree and `cd` into it (useful to run `claude` and `agy` in parallel on the same repo).
- **Local private overrides**: create `~/.myzshrc.local` for machine-specific secrets or env vars (ignored by Git).

## Ghostty (`ghostty/config`)

Configured for macOS with a native tabs workflow (multiple parallel `claude` / `agy` sessions):

- **Typography & theme**: `JetBrains Mono` 14 (commented `Monaco` 15 fallback to match iTerm2) + `TokyoNight` theme.
- **Native tabs & persistence**: `macos-titlebar-style = tabs`, `window-save-state = always`, `confirm-close-surface = true`, 50 MB scrollback.
- **Task notifications**: native macOS desktop notifications + tab bell icon (🔔) + dock bounce when background commands (>10s) finish, without alert sound.
- **Useful shortcuts** (in addition to macOS defaults `Cmd+T`, `Cmd+1..9`, `Cmd+Shift+[/]`):
  - `Cmd + Shift + R` — rename current tab (`prompt_tab_title`)
  - `Cmd + Shift + O` — native tab grid overview (`toggle_tab_overview`)
  - `Cmd + Shift + P` — Ghostty command palette
  - `Cmd + Shift + ,` — live-reload config
  - `Shift + Enter` — insert newline in multi-line CLI prompts (`claude` / `agy`)

## Git (`gitconfig/`)

`~/.gitconfig` includes `gitconfig/gitconfig-template`, which sets shared defaults (`fetch.prune`, `diff.algorithm = histogram`, `diff.colorMoved`, `rerere`) and selects identity, SSH key, and GPG signing key automatically based on repository directory under `~/gr/`. Global ignore rules (`gitconfig/ignore`) are symlinked to `~/.config/git/ignore` (including `.DS_Store`, `**/.claude/settings.local.json`, `**/CLAUDE.local.md`, and `**/.antigravitycli/`).

| Directory | Profile | GPG Signing |
|---|---|---|
| `~/gr/github/` | `gitconfig-github` | Yes |
| `~/gr/gitlab/` | `gitconfig-gitlab` | Yes |
| `~/gr/bitbucket/` | `gitconfig-bitbucket` | No |
| `~/gr/bitbucket_oloodi/` | `gitconfig-bitbucket-oloodi` | Yes |
| `~/gr/cloud-source/` | `gitconfig-cloud-source` | No |

## SSH (`ssh/config`)

Symlinked to `~/.ssh/config` with `600` permissions enforced by `scripts/sync.sh`. Private keys (`~/.ssh/id_*`) are never stored in this repository.

## Homebrew (`Brewfile`)

Install or verify all Homebrew packages and casks from the repo root:

```bash
brew bundle check     # Verify everything in Brewfile is installed
brew bundle install   # Install missing packages on a new Mac
```
