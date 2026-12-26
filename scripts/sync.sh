#!/usr/bin/env bash
set -euo pipefail

# Idempotent dotfiles sync & verification script.
# - Manages symlinks (Ghostty config) safely without overwriting existing files.
# - Verifies non-destructive includes in ~/.zshrc and ~/.gitconfig.
#
# Usage:
#   ./scripts/sync.sh             # Apply symlinks and verify setup
#   ./scripts/sync.sh --dry-run   # Show what would be done without modifying anything
#   ./scripts/sync.sh --check     # Check-only mode (exits non-zero if anything is out of sync)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

DRY_RUN=false
CHECK_ONLY=false

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n)
      DRY_RUN=true
      ;;
    --check)
      CHECK_ONLY=true
      DRY_RUN=true
      ;;
    -h|--help)
      sed -n '3,12p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

ISSUES=0

log_ok()   { printf "[OK]   %s\n" "$1"; }
log_plan() { printf "[PLAN] %s\n" "$1"; }
log_done() { printf "[LINK] %s\n" "$1"; }
log_warn() { printf "[WARN] %s\n" "$1"; ISSUES=$((ISSUES + 1)); }

ensure_symlink() {
  local source_path="$1"
  local target_path="$2"
  local target_dir
  target_dir="$(dirname "$target_path")"

  if [[ ! -e "$source_path" ]]; then
    log_warn "Source missing: $source_path"
    return
  fi

  if [[ -L "$target_path" ]]; then
    local current_target
    current_target="$(readlink "$target_path")"
    if [[ "$current_target" == "$source_path" ]]; then
      log_ok "$target_path -> $source_path"
      return
    else
      if [[ "$DRY_RUN" == true ]]; then
        log_plan "Would update symlink: $target_path ($current_target -> $source_path)"
        if [[ "$CHECK_ONLY" == true ]]; then
          ISSUES=$((ISSUES + 1))
        fi
      else
        ln -sfn "$source_path" "$target_path"
        log_done "Updated symlink: $target_path -> $source_path"
      fi
      return
    fi
  fi

  if [[ -e "$target_path" ]]; then
    local backup_path="${target_path}.backup.$(date +%Y%m%d%H%M%S)"
    if [[ "$DRY_RUN" == true ]]; then
      log_plan "Would back up $target_path -> $backup_path and link -> $source_path"
      if [[ "$CHECK_ONLY" == true ]]; then
        ISSUES=$((ISSUES + 1))
      fi
    else
      mv "$target_path" "$backup_path"
      ln -s "$source_path" "$target_path"
      log_done "Backed up existing file to $backup_path and linked $target_path -> $source_path"
    fi
    return
  fi

  if [[ "$DRY_RUN" == true ]]; then
    log_plan "Would create symlink: $target_path -> $source_path"
    if [[ "$CHECK_ONLY" == true ]]; then
      ISSUES=$((ISSUES + 1))
    fi
  else
    mkdir -p "$target_dir"
    ln -s "$source_path" "$target_path"
    log_done "Created symlink: $target_path -> $source_path"
  fi
}

check_file_contains() {
  local file_path="$1"
  local pattern="$2"
  local description="$3"
  local hint="$4"

  if [[ ! -f "$file_path" ]]; then
    log_warn "$description: $file_path not found (expected: $hint)"
  elif grep -Fq "$pattern" "$file_path"; then
    log_ok "$description ($file_path)"
  else
    log_warn "$description missing in $file_path — add: $hint"
  fi
}

ensure_defaults_int() {
  local domain="$1"
  local key="$2"
  local expected="$3"
  local label="$4"

  local current
  current="$(defaults read "$domain" "$key" 2>/dev/null || echo "__unset__")"
  if [[ "$current" == "$expected" ]]; then
    log_ok "$label ($key=$expected)"
  elif [[ "$DRY_RUN" == true ]]; then
    log_plan "Would set $label: defaults write $domain $key -int $expected (currently $current)"
    if [[ "$CHECK_ONLY" == true ]]; then
      ISSUES=$((ISSUES + 1))
    fi
  else
    defaults write "$domain" "$key" -int "$expected"
    log_done "Set $label ($key=$expected)"
  fi
}

echo "Dotfiles repo: $REPO_DIR"
if [[ "$CHECK_ONLY" == true ]]; then
  echo "Mode: check"
elif [[ "$DRY_RUN" == true ]]; then
  echo "Mode: dry-run"
else
  echo "Mode: apply"
fi
echo

# 1. Symlinks
ensure_symlink "$REPO_DIR/ghostty/config" "$HOME/.config/ghostty/config"
ensure_symlink "$REPO_DIR/gitconfig/ignore" "$HOME/.config/git/ignore"
ensure_symlink "$REPO_DIR/ssh/config" "$HOME/.ssh/config"
ensure_symlink "$REPO_DIR/iterm2/profiles.json" "$HOME/Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json"
ensure_symlink "$REPO_DIR/zed/settings.json" "$HOME/.config/zed/settings.json"

# Ensure SSH config permissions are strict (600) so OpenSSH never complains
if [[ -f "$REPO_DIR/ssh/config" ]]; then
  SSH_MODE="$(stat -f '%Lp' "$REPO_DIR/ssh/config" 2>/dev/null || stat -c '%a' "$REPO_DIR/ssh/config" 2>/dev/null || echo '')"
  if [[ "$SSH_MODE" == "600" ]]; then
    log_ok "SSH config permissions (600)"
  elif [[ "$DRY_RUN" == true ]]; then
    log_plan "Would set permissions 600 on $REPO_DIR/ssh/config (currently $SSH_MODE)"
    if [[ "$CHECK_ONLY" == true ]]; then
      ISSUES=$((ISSUES + 1))
    fi
  else
    chmod 600 "$REPO_DIR/ssh/config"
    log_done "Set permissions 600 on $REPO_DIR/ssh/config"
  fi
fi

# 2. Non-destructive checks for ~/.zshrc and ~/.gitconfig
check_file_contains \
  "$HOME/.zshrc" \
  "dotfiles/zsh/.myzshrc" \
  "Zsh config sourced" \
  "[ -f ~/gr/github/bwnyasse/dotfiles/zsh/.myzshrc ] && source ~/gr/github/bwnyasse/dotfiles/zsh/.myzshrc"

check_file_contains \
  "$HOME/.gitconfig" \
  "dotfiles/gitconfig/gitconfig-template" \
  "Git template included" \
  "[include] path = ~/gr/github/bwnyasse/dotfiles/gitconfig/gitconfig-template"

# 3. Validate Ghostty config if Ghostty is installed
GHOSTTY_BIN=""
if command -v ghostty >/dev/null 2>&1; then
  GHOSTTY_BIN="$(command -v ghostty)"
elif [[ -x "/Applications/Ghostty.app/Contents/MacOS/ghostty" ]]; then
  GHOSTTY_BIN="/Applications/Ghostty.app/Contents/MacOS/ghostty"
fi

if [[ -n "$GHOSTTY_BIN" ]]; then
  if "$GHOSTTY_BIN" +validate-config --config-file="$REPO_DIR/ghostty/config" >/dev/null 2>&1; then
    log_ok "Ghostty config valid ($("$GHOSTTY_BIN" --version | head -n 1))"
  else
    log_warn "Ghostty config validation failed — run: $GHOSTTY_BIN +validate-config --config-file=$REPO_DIR/ghostty/config"
  fi
fi

# 4. Validate JSON configs (iTerm2 & Zed)
if command -v python3 >/dev/null 2>&1; then
  if [[ -f "$REPO_DIR/iterm2/profiles.json" ]]; then
    if python3 -m json.tool "$REPO_DIR/iterm2/profiles.json" >/dev/null 2>&1; then
      log_ok "iTerm2 Dynamic Profile JSON valid"
    else
      log_warn "iTerm2 Dynamic Profile JSON invalid: $REPO_DIR/iterm2/profiles.json"
    fi
  fi
  if [[ -f "$REPO_DIR/zed/settings.json" ]]; then
    if python3 -m json.tool "$REPO_DIR/zed/settings.json" >/dev/null 2>&1; then
      log_ok "Zed settings JSON valid"
    else
      log_warn "Zed settings JSON invalid: $REPO_DIR/zed/settings.json"
    fi
  fi
fi

# 5. Persist iTerm2 global appearance preferences (left vertical tabs + Dark High Contrast)
if [[ -d "/Applications/iTerm.app" ]]; then
  ensure_defaults_int "com.googlecode.iterm2" "TabViewType" "2" "iTerm2 left vertical tab bar"
  ensure_defaults_int "com.googlecode.iterm2" "TabStyleWithAutomaticOption" "3" "iTerm2 Dark High Contrast theme"
fi

echo
if [[ "$ISSUES" -gt 0 ]]; then
  echo "Completed with $ISSUES issue(s)."
  exit 1
fi

echo "All checks passed."
