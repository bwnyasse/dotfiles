# dotfiles

Personal macOS dotfiles for Zsh, Git, SSH, Ghostty, and Homebrew.

## Quick Start

```bash
./scripts/sync.sh --dry-run   # Preview symlinks & checks
./scripts/sync.sh             # Apply symlinks and verify setup
./scripts/sync.sh --check     # Check-only mode (non-zero on drift)
brew bundle check --no-upgrade
```

`scripts/sync.sh` never overwrites `~/.zshrc` or `~/.gitconfig`; it backs up any existing non-symlink target before linking.

## Documentation

| Topic | File | Guide |
|---|---|---|
| Zsh & CLI helpers | `zsh/` | [docs/zsh.md](docs/zsh.md) |
| iTerm2 (Dynamic Profile) | `iterm2/profiles.json` | [docs/iterm2.md](docs/iterm2.md) |
| Ghostty (macOS tabs) | `ghostty/config` | [docs/ghostty.md](docs/ghostty.md) |
| Zed (true black theme) | `zed/settings.json` | symlinked to `~/.config/zed/settings.json` |
| Git profiles & SSH | `gitconfig/`, `ssh/config` | [docs/git-and-ssh.md](docs/git-and-ssh.md) |
| Homebrew packages | `Brewfile` | [docs/brew.md](docs/brew.md) |
| Disk & repo maintenance | `scripts/` | [docs/maintenance.md](docs/maintenance.md) |
