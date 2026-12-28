# iTerm2 (`iterm2/profiles.json`)

Versioned as an iTerm2 **Dynamic Profile** symlinked to `~/Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json` via `./scripts/sync.sh`. Changes hot-reload live without restarting iTerm2.

## `CLI Agents` Profile

Inherits from your `Default` profile (preserving `Monaco 15`, `#000000` background, `#bbbbbb` foreground) and adds CLI-focused upgrades:

- **Unlimited scrollback** (`Unlimited Scrollback: true`) for long `claude` / `agy` transcripts.
- **Safe tab closing** (`Prompt Before Closing 2: 2`) — confirms `Cmd + W` only when a process is running.
- **Quiet notifications** (`Silence Bell: true`, `Visual Bell: false`, `BM Growl: true`, `Send Terminal Generated Alerts: true`).
- **Directory recycling** (`Custom Directory: "Recycle"`) — `Cmd + T` opens in the current project folder.
- **Option keys**: Left Option = `Esc+` (for shortcuts like `Option+P` in Claude Code), Right Option = `Normal` (preserves macOS special characters).
- **Line spacing**: `Vertical Spacing: 1.06` for easier reading.
- **Rich Tabs with short path**: keeps iTerm2 Rich Tabs enabled (showing Claude Code working/waiting status) while replacing the verbose `/Users/...` directory line with `\(user.short_path)` (e.g. `Oloodi/notairo`, published automatically by `zsh/.myzshrc` on `cd`).
- **Cmd+Click files in Zed**: Semantic History opens clicked paths (with optional `:line`) directly in your existing Zed window (`/opt/homebrew/bin/zed -e`).

## First-Time Activation

Open `iTerm2 → Settings → Profiles`, select **`CLI Agents`**, and click **Other Actions… → Set as Default**.

## Shell Integration & Tab Colors

When running inside iTerm2 (`$TERM_PROGRAM == "iTerm.app"`), `zsh/.myzshrc` automatically loads the bundled `iterm2_shell_integration.zsh` (unlocking `Cmd + Shift + ↑/↓` prompt jumps).

- **Clean tab titles**: `cl` and `ag` set the tab title to `<PROJECT>-<MODEL>` (e.g. `NOTAIRO-OPUS`, `NOTAIRO-NEON`, `NOTAIRO-FLASH`, detected from `--model` or `settings.json`), while iTerm2 appends `(claude)` / `(agy)` automatically. `cl` also sets `CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1` so Claude Code never overwrites your project title.
- **Per-project tab colors**: `cl` and `ag` assign a deterministic full-color tint per project (13 vibrant colors), so `NOTAIRO-OPUS (claude)` and `NOTAIRO-NEON (agy)` — or monorepo subfolders under `krow/` — share the exact same color. Override any project color in `~/.myzshrc.local` with `TAB_PROJECT_COLORS[notairo]="#2563eb"`, or tint manually with `tabcolor <project|amber|blue|teal|indigo|green|purple|red|orange|reset|#RRGGBB>`.
- **Window appearance**: `./scripts/sync.sh` persists the left vertical tab bar (`TabViewType=2`) and `Dark (High Contrast)` theme (`TabStyleWithAutomaticOption=3`) for vivid full-color tabs.

## Split & Diff Review Workflow

- **`Cmd + D`** — open a vertical split in the same project directory (thanks to `Custom Directory: "Recycle"`) while `claude` / `agy` keeps running on the left.
- **`rv`** — smart side-by-side `git-delta` review (uncommitted changes + untracked files, or automatically the last commit when clean; `rv 3` for last 3 commits, `rv -u` for unified).
- **`Cmd + Shift + Enter`** — temporarily maximize/restore the active split pane (`Maximize Active Pane`) for full-width side-by-side diffs.
- **`Cmd + [` / `Cmd + ]`** — switch between split panes; **`Cmd + W`** closes the empty split cleanly.

## Save & Restore Active CLI Sessions

Snapshot all running `claude` and `agy` TTY sessions (with working directories, flags, and exact session/conversation IDs) before restarting iTerm2 or macOS:

```zsh
iterm-save                         # Writes iterm2-sessions.local.json + .md (gitignored)
iterm-list                         # Show saved sessions
iterm-restore --dry-run            # Preview tabs & resume commands
iterm-restore                      # Open all saved sessions in a new iTerm2 window ('CLI Agents' profile)
iterm-restore --in-place           # Resume inside existing idle tabs (keeps Window Arrangement Tab Groups)
iterm-restore --filter notairo     # Restore only matching project(s)
iterm-zed                          # Open all active iTerm2 project folders in one Zed workspace
```
