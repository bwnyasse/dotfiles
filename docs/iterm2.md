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
- **Tab subtitle**: `Show Rich Tab Content` is enabled by default; set it to `false` in `iterm2/profiles.json` to hide the path line under each tab title in the left sidebar.

## First-Time Activation

Open `iTerm2 → Settings → Profiles`, select **`CLI Agents`**, and click **Other Actions… → Set as Default**.

## Shell Integration & Tab Colors

When running inside iTerm2 (`$TERM_PROGRAM == "iTerm.app"`), `zsh/.myzshrc` automatically loads the bundled `iterm2_shell_integration.zsh` (unlocking `Cmd + Shift + ↑/↓` prompt jumps) and tints tabs via `cl` (warm amber), `ag` (indigo), or `tabcolor <color|reset>`.

## Save & Restore Active CLI Sessions

Snapshot all running `claude` and `agy` TTY sessions (with working directories, flags, and exact session/conversation IDs) before restarting iTerm2 or macOS:

```zsh
iterm-save                         # Writes iterm2-sessions.local.json + .md (gitignored)
iterm-list                         # Show saved sessions
iterm-restore --dry-run            # Preview tabs & resume commands
iterm-restore                      # Open all saved sessions in a new iTerm2 window ('CLI Agents' profile)
iterm-restore --filter notairo     # Restore only matching project(s)
```
