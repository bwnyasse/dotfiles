# Homebrew (`Brewfile`)

Curated list of Homebrew taps, formulae, and casks at the repository root.

## Common Commands

```bash
brew bundle check --no-upgrade   # Verify all listed packages are installed
brew bundle install              # Install missing packages on a new Mac
```

To inspect what is currently installed on the machine before updating `Brewfile`:

```bash
brew bundle dump --file=- --taps --brews --casks --no-vscode --no-mas --no-go --no-cargo --no-uv --no-npm --no-krew
```
