# Fuzzy-jump to any Git repository under ~/gr (requires fzf)
cdp() {
  local root="$HOME/gr"
  local target
  target="$(
    find "$root" -maxdepth 4 \
      \( -name node_modules -o -name .dart_tool -o -name build -o -name .venv -o -name dist -o -name .next \) -prune \
      -o -name .git -print 2>/dev/null \
    | sed -e "s|^$root/||" -e 's|/\.git$||' \
    | sort -u \
    | fzf --prompt="project> " --height=40% --reverse
  )"
  [[ -n "$target" ]] && cd "$root/$target"
}

# Switch gcloud config directory for the current tab only (CLOUDSDK_CONFIG)
# Usage: gcp-use                (list available profiles & current active)
#        gcp-use <profile>      (e.g. gcp-use perso -> ~/.config/gcloud-perso)
#        gcp-use default        (reset to ~/.config/gcloud)
gcp-use() {
  if [[ -z "$1" ]]; then
    echo "Active CLOUDSDK_CONFIG: ${CLOUDSDK_CONFIG:-$HOME/.config/gcloud (default)}"
    echo "Available profiles:"
    local d name
    for d in "$HOME"/.config/gcloud*(N/); do
      name="${d:t}"
      if [[ "$name" == "gcloud" ]]; then
        echo "  - default ($d)"
      else
        echo "  - ${name#gcloud-} ($d)"
      fi
    done
    return 0
  fi

  if [[ "$1" == "default" ]]; then
    unset CLOUDSDK_CONFIG
    echo "Switched tab to default gcloud config ($HOME/.config/gcloud)"
    return 0
  fi

  local dir="$HOME/.config/gcloud-$1"
  if [[ ! -d "$dir" ]]; then
    echo "error: gcloud profile directory not found: $dir" >&2
    return 1
  fi
  export CLOUDSDK_CONFIG="$dir"
  echo "Switched tab CLOUDSDK_CONFIG -> $CLOUDSDK_CONFIG"
}

# Pretty Git diff review for AI changes (powered by git-delta)
# Usage:
#   review           # Working tree diff vs HEAD + untracked files
#   review -s        # Same in side-by-side mode (great after Cmd+Shift+Enter zoom)
#   review main      # Review all commits since `main`
#   review -s HEAD~3 # Side-by-side review of last 3 commits
review() {
  local side_by_side=false
  local ref=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -s|--side|--side-by-side)
        side_by_side=true
        shift
        ;;
      -h|--help)
        echo "Usage: review [-s|--side-by-side] [git-ref]"
        return 0
        ;;
      *)
        ref="$1"
        shift
        ;;
    esac
  done

  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
    echo "error: not inside a git repository" >&2
    return 1
  }

  local -a delta_env=()
  if [[ "$side_by_side" == true ]]; then
    delta_env=(DELTA_FEATURES="+side-by-side")
  fi

  if [[ -n "$ref" ]]; then
    {
      echo "=== Diff vs ${ref} ==="
      git --no-pager diff --stat "${ref}...HEAD"
      echo
      git --no-pager diff --color=always "${ref}...HEAD"
    } | if command -v delta >/dev/null 2>&1; then
          env "${delta_env[@]}" delta --paging=always
        else
          less -R --mouse --wheel-lines=3
        fi
    return $?
  fi

  local untracked
  untracked="$(git ls-files --others --exclude-standard)"

  {
    echo "=== Status ==="
    git status -sb
    echo
    if ! git diff --quiet HEAD 2>/dev/null; then
      echo "=== Tracked changes (vs HEAD) ==="
      git --no-pager diff --stat HEAD
      echo
      git --no-pager diff --color=always HEAD
    fi
    if [[ -n "$untracked" ]]; then
      echo "=== New untracked files ==="
      local f
      while IFS= read -r f; do
        [[ -f "$f" ]] || continue
        git --no-pager diff --no-index --color=always /dev/null "$f" || true
      done <<< "$untracked"
    fi
  } | if command -v delta >/dev/null 2>&1; then
        env "${delta_env[@]}" delta --paging=always
      else
        less -R --mouse --wheel-lines=3
      fi
}

# Create a sibling Git worktree & cd into it (great for parallel claude/agy tabs)
# Usage: wtnew <branch-name> [base-ref]
wtnew() {
  local branch="$1"
  local base="${2:-HEAD}"
  if [[ -z "$branch" ]]; then
    echo "Usage: wtnew <branch-name> [base-ref]" >&2
    return 1
  fi

  local repo_root repo_name safe_branch wt_dir
  repo_root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "error: not inside a git repository" >&2
    return 1
  }
  repo_name="$(basename "$repo_root")"
  safe_branch="${branch//\//-}"
  wt_dir="$(dirname "$repo_root")/${repo_name}-${safe_branch}"

  if git show-ref --verify --quiet "refs/heads/$branch"; then
    git worktree add "$wt_dir" "$branch" || return 1
  else
    git worktree add -b "$branch" "$wt_dir" "$base" || return 1
  fi
  cd "$wt_dir"
}
