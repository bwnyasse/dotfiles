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

# Smart Git diff review for AI changes (powered by git-delta, side-by-side by default)
# Usage:
#   rv              # Working tree changes + untracked files, OR last commit if tree is clean
#   rv 3            # Last 3 commits (HEAD~3..HEAD)
#   rv main         # Branch diff vs main (main...HEAD)
#   rv -u [...]     # Unified view instead of side-by-side
review() {
  local side_by_side=true
  local target=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -s|--side|--side-by-side)
        side_by_side=true
        shift
        ;;
      -u|--unified)
        side_by_side=false
        shift
        ;;
      -h|--help)
        echo "Usage: rv [-u|--unified] [N | git-ref]"
        echo "  rv        Show uncommitted changes (or last commit if working tree is clean)"
        echo "  rv 3      Show last 3 commits"
        echo "  rv main   Show branch diff against main"
        return 0
        ;;
      *)
        target="$1"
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

  _rv_page() {
    if command -v delta >/dev/null 2>&1; then
      env "${delta_env[@]}" delta --paging=always
    else
      less -R --mouse --wheel-lines=3
    fi
  }

  # Explicit numeric count: rv 3 -> HEAD~3..HEAD
  if [[ "$target" =~ ^[0-9]+$ ]]; then
    {
      echo "=== Last ${target} commit(s) (HEAD~${target}..HEAD) ==="
      git --no-pager log -n "$target" --oneline
      echo
      git --no-pager diff --stat "HEAD~${target}..HEAD"
      echo
      git --no-pager diff --color=always "HEAD~${target}..HEAD"
    } | _rv_page
    return $?
  fi

  # Explicit git ref: rv main -> main...HEAD
  if [[ -n "$target" ]]; then
    {
      echo "=== Diff vs ${target} ==="
      git --no-pager log --oneline "${target}..HEAD"
      echo
      git --no-pager diff --stat "${target}...HEAD"
      echo
      git --no-pager diff --color=always "${target}...HEAD"
    } | _rv_page
    return $?
  fi

  # No argument: inspect working tree; if clean, automatically show last commit
  local untracked
  untracked="$(git ls-files --others --exclude-standard)"
  local has_tracked_diff=false
  if ! git diff --quiet HEAD 2>/dev/null; then
    has_tracked_diff=true
  fi

  if [[ "$has_tracked_diff" == false && -z "$untracked" ]]; then
    {
      echo "=== Working tree clean — Last commit (HEAD) ==="
      git --no-pager log -1 --stat
      echo
      if git rev-parse --verify --quiet HEAD~1 >/dev/null; then
        git --no-pager diff --color=always HEAD~1..HEAD
      else
        git --no-pager show --color=always --format= HEAD
      fi
    } | _rv_page
    return $?
  fi

  {
    echo "=== Uncommitted changes ==="
    git status -sb
    echo
    if [[ "$has_tracked_diff" == true ]]; then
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
  } | _rv_page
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
