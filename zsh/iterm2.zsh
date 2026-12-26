# iTerm2 Shell Integration, Rich Tabs short_path, per-project tab colors, and cl/ag launchers

# iTerm2 Shell Integration (loaded only inside iTerm2; zero overhead in Ghostty)
if [[ "$TERM_PROGRAM" == "iTerm.app" && -f "/Applications/iTerm.app/Contents/Resources/iterm2_shell_integration.zsh" ]]; then
  source "/Applications/iTerm.app/Contents/Resources/iterm2_shell_integration.zsh"
fi

# Publish concise project path to iTerm2 as `user.short_path` (for Rich Tabs: `\(user.short_path)`)
# Example: ~/gr/github/Oloodi/notairo -> Oloodi/notairo
_iterm2_update_short_path() {
  [[ "$TERM_PROGRAM" == "iTerm.app" ]] || return 0
  local short="${PWD#$HOME/gr/github/}"
  if [[ "$short" == "$PWD" ]]; then
    short="${PWD/#$HOME/~}"
  fi
  short="${short%.git}"
  local b64
  b64="$(printf '%s' "$short" | base64 | tr -d '\n')"
  printf '\e]1337;SetUserVar=short_path=%s\a' "$b64"
}
if [[ "$TERM_PROGRAM" == "iTerm.app" && -o interactive ]]; then
  autoload -Uz add-zsh-hook
  add-zsh-hook chpwd _iterm2_update_short_path
  _iterm2_update_short_path
fi

# Set terminal/tab title (iTerm2 & Ghostty)
tabtitle() {
  printf '\e]1;%s\a\e]2;%s\a' "$*" "$*"
}

# Set iTerm2 tab background color (no-op in other terminals)
# Usage: tabcolor project|amber|blue|teal|indigo|green|purple|red|orange|reset|#RRGGBB
tabcolor() {
  [[ "$TERM_PROGRAM" == "iTerm.app" ]] || return 0
  local hex=""
  case "${1:-reset}" in
    reset|default|off)
      printf '\e]6;1;bg;*;default\a'
      return 0
      ;;
    project)       hex="$(_tab_project_color)" ;;
    amber|claude)  hex="d97706" ;;
    orange)        hex="ea580c" ;;
    blue)          hex="2563eb" ;;
    teal)          hex="0d9488" ;;
    indigo|agy)    hex="4f46e5" ;;
    green)         hex="16a34a" ;;
    purple)        hex="7c3aed" ;;
    red)           hex="dc2626" ;;
    \#[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F])
      hex="${1#\#}"
      ;;
    *)
      echo "Usage: tabcolor <project|amber|blue|teal|indigo|green|purple|red|orange|reset|#RRGGBB>" >&2
      return 1
      ;;
  esac
  hex="${hex#\#}"
  local r=$((16#${hex:0:2}))
  local g=$((16#${hex:2:2}))
  local b=$((16#${hex:4:2}))
  printf '\e]6;1;bg;red;brightness;%d\a\e]6;1;bg;green;brightness;%d\a\e]6;1;bg;blue;brightness;%d\a' "$r" "$g" "$b"
}

# Resolve top-level project group key under ~/gr/<host>/<org>/<project>
# (so monorepo subfolders like krow/tutorial-engine and krow/krow-workforce-web share the same color)
_tab_project_group() {
  local rel="${PWD#$HOME/gr/}"
  local key=""
  if [[ "$rel" != "$PWD" ]]; then
    local -a segs
    segs=(${(s:/:)rel})
    if (( ${#segs} >= 3 )); then
      key="${segs[3]}"
    else
      key="${segs[-1]}"
    fi
  else
    key="${PWD:t}"
  fi
  key="${key%.git}"
  echo "${key:l}"
}

# Deterministic 13-color vibrant palette by project (optional overrides via TAB_PROJECT_COLORS[proj]="#RRGGBB")
typeset -gA TAB_PROJECT_COLORS
_tab_project_color() {
  local key
  key="$(_tab_project_group)"
  if [[ -n "${TAB_PROJECT_COLORS[$key]}" ]]; then
    echo "${TAB_PROJECT_COLORS[$key]#\#}"
    return 0
  fi

  # Cobalt Blue, Emerald Green, Bright Orange, Vivid Violet, Bright Teal, Ruby Rose,
  # Indigo, Lime Moss, Magenta, Sky Blue, Amber Gold, Slate, Crimson Red
  local -a palette=(
    2563eb 16a34a ea580c 7c3aed 0d9488 be123c 4f46e5
    65a30d db2777 0284c7 d97706 475569 dc2626
  )
  local h=47 i ch
  for (( i = 1; i <= ${#key}; i++ )); do
    ch="${key[i]}"
    (( h = (h * 53 + #ch) & 0x7fffffff ))
  done
  echo "${palette[$(( (h % ${#palette}) + 1 ))]}"
}

# Compute concise uppercase project label for tab titles (iTerm2 appends (claude)/(agy) automatically)
_tab_project_label() {
  local dir="${PWD:t}"
  dir="${dir%.git}"
  case "$dir" in
    web|app|api|frontend|backend|client|server|src)
      local parent="${PWD:h:t}"
      parent="${parent%.git}"
      echo "${parent:u}/${dir:u}"
      ;;
    *)
      echo "${dir:u}"
      ;;
  esac
}

# Extract a concise uppercase model tag from CLI flags (--model) or tool settings.json
_tab_model_tag() {
  local tool="$1"
  shift
  local raw="" prev="" arg=""
  for arg in "$@"; do
    if [[ "$prev" == "--model" ]]; then
      raw="$arg"
      break
    fi
    if [[ "$arg" == --model=* ]]; then
      raw="${arg#--model=}"
      break
    fi
    prev="$arg"
  done

  if [[ -z "$raw" ]]; then
    local cfg=""
    if [[ "$tool" == "claude" ]]; then
      cfg="$HOME/.claude/settings.json"
    elif [[ "$tool" == "agy" ]]; then
      cfg="$HOME/.gemini/antigravity-cli/settings.json"
    fi
    if [[ -f "$cfg" ]]; then
      raw="$(sed -nE 's/^[[:space:]]*"model"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$cfg" | head -n 1)"
    fi
  fi

  [[ -z "$raw" ]] && return 0
  local lower="${raw:l}"
  case "$lower" in
    *opus*)         echo "OPUS" ;;
    *sonnet*)       echo "SONNET" ;;
    *haiku*)        echo "HAIKU" ;;
    *fable*)        echo "FABLE" ;;
    *neon*)         echo "NEON" ;;
    *carbon*)       echo "CARBON" ;;
    *helium*)       echo "HELIUM" ;;
    *hydrogen*)     echo "HYDROGEN" ;;
    *flash*)        echo "FLASH" ;;
    *orchestrator*) echo "ORCH" ;;
    *pro*)          echo "PRO" ;;
    *)
      local fallback="${raw%%[\[ \(]*}"
      echo "${fallback:u}"
      ;;
  esac
}

# Launch Claude Code with uppercase project-model title (locked against Claude overwrites) & per-project tab color
cl() {
  local label model_tag title
  label="$(_tab_project_label)"
  model_tag="$(_tab_model_tag claude "$@")"
  title="${label}${model_tag:+-$model_tag}"
  tabtitle "${title}"
  tabcolor project
  CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1 command claude "$@"
  local rc=$?
  tabcolor reset
  return $rc
}

# Launch Antigravity CLI with uppercase project-model title & per-project tab color
ag() {
  local label model_tag title
  label="$(_tab_project_label)"
  model_tag="$(_tab_model_tag agy "$@")"
  title="${label}${model_tag:+-$model_tag}"
  tabtitle "${title}"
  tabcolor project
  command agy "$@"
  local rc=$?
  tabcolor reset
  return $rc
}
