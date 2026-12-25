# Ghostty (`ghostty/config`)

Symlinked to `~/.config/ghostty/config` via `./scripts/sync.sh`. Configured for macOS with a native tabs workflow (parallel `claude` / `agy` sessions).

## Highlights

- **Typography & theme**: `JetBrains Mono` 14 (commented `Monaco` 15 fallback to match iTerm2) + `TokyoNight` theme.
- **Native tabs & persistence**: `macos-titlebar-style = tabs`, `window-save-state = always`, `confirm-close-surface = true`, 50 MB scrollback.
- **Task notifications**: native macOS desktop notifications + tab bell badge (🔔) + dock bounce when background commands (>10s) finish, without alert sound.

## Useful Shortcuts

In addition to macOS defaults (`Cmd+T`, `Cmd+1..9`, `Cmd+Shift+[/]`):

| Shortcut | Action |
|---|---|
| `Cmd + Shift + R` | Rename current tab (`prompt_tab_title`) |
| `Cmd + Shift + O` | Native tab grid overview (`toggle_tab_overview`) |
| `Cmd + Shift + P` | Ghostty command palette |
| `Cmd + Shift + ,` | Live-reload `ghostty/config` |
| `Shift + Enter` | Insert newline in multi-line CLI prompts (`claude` / `agy`) |

## Validation

```bash
/Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config
```
