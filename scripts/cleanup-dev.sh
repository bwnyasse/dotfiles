#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# cleanup-dev.sh — Unified dev artifact cleaner for ~/gr/
# ============================================================================
# Consolidates: clean.sh, cleanup_builds.sh, flutter_cleaner.sh
# Scans for: node_modules, __pycache__, venv, .venv, build, .dart_tool,
#            .gradle, .fvm, and other dev caches
#
# Usage:
#   cleanup-dev.sh                    # Interactive scan + cleanup
#   cleanup-dev.sh --dry-run          # Show what would be deleted
#   cleanup-dev.sh --force            # Delete without confirmation
#   cleanup-dev.sh --exclude myrepo   # Exclude a repo (additive with .cleanignore)
#   cleanup-dev.sh --select           # Choose which repos to clean interactively
# ============================================================================

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
GRAY='\033[0;90m'
BOLD='\033[1m'
NC='\033[0m'

# --- Config ---
BASE_DIR="${CLEANUP_BASE_DIR:-$HOME/gr}"
CLEANIGNORE_FILE="$BASE_DIR/.cleanignore"
ARTIFACT_DIRS=("node_modules" "__pycache__" "venv" ".venv" "ven" "env" "build" ".dart_tool" ".gradle" ".fvm")
SOURCE_DIRS=("github" "gitlab" "bitbucket" "bitbucket_oloodi" "cloud-source")

# --- State ---
DRY_RUN=false
FORCE=false
SELECT_MODE=false
EXTRA_EXCLUDES=()
declare -A REPO_SIZES         # repo_path -> total_kb
declare -A REPO_ARTIFACTS     # repo_path -> list of artifact paths
declare -A REPO_GIT_DIRTY     # repo_path -> "dirty" or "clean"
EXCLUDE_PATTERNS=()

# --- Helpers ---
human_size() {
    local kb=$1
    if [ "$kb" -ge 1048576 ]; then
        printf "%.1f GB" "$(echo "scale=1; $kb/1048576" | bc -l 2>/dev/null || echo "$((kb/1048576))")"
    elif [ "$kb" -ge 1024 ]; then
        printf "%.1f MB" "$(echo "scale=1; $kb/1024" | bc -l 2>/dev/null || echo "$((kb/1024))")"
    else
        printf "%d KB" "$kb"
    fi
}

# --- Load .cleanignore ---
load_cleanignore() {
    EXCLUDE_PATTERNS=()
    if [ -f "$CLEANIGNORE_FILE" ]; then
        while IFS= read -r line || [ -n "$line" ]; do
            # Skip comments and empty lines
            line=$(echo "$line" | sed 's/#.*//' | xargs)
            [ -z "$line" ] && continue
            EXCLUDE_PATTERNS+=("$line")
        done < "$CLEANIGNORE_FILE"
    fi
    # Add --exclude flags
    for ex in "${EXTRA_EXCLUDES[@]}"; do
        EXCLUDE_PATTERNS+=("$ex")
    done
}

# Check if a path matches any exclude pattern
is_excluded() {
    local path="$1"
    for pattern in "${EXCLUDE_PATTERNS[@]}"; do
        # Match if the pattern appears anywhere in the path
        if [[ "$path" == *"$pattern"* ]]; then
            return 0
        fi
    done
    return 1
}

# Get repo root from an artifact path (first 3 components: source/org/repo)
get_repo_root() {
    local path="$1"
    echo "$path" | awk -F/ '{
        if(NF >= 3) print $1"/"$2"/"$3
        else print $0
    }'
}

# Check if repo has uncommitted git changes
check_git_dirty() {
    local repo_path="$1"
    local full_path="$BASE_DIR/$repo_path"

    # Find the nearest .git directory
    local check_path="$full_path"
    while [ "$check_path" != "$BASE_DIR" ] && [ "$check_path" != "/" ]; do
        if [ -d "$check_path/.git" ]; then
            cd "$check_path" 2>/dev/null || return 1
            if ! git diff-index --quiet HEAD -- 2>/dev/null || [ -n "$(git ls-files --others --exclude-standard 2>/dev/null | head -1)" ]; then
                cd - >/dev/null 2>&1
                return 0  # dirty
            fi
            cd - >/dev/null 2>&1
            return 1  # clean
        fi
        check_path=$(dirname "$check_path")
    done
    return 1  # no git found, assume clean
}

# --- Scan ---
scan_artifacts() {
    echo -e "${BLUE}${BOLD}Scanning $BASE_DIR for dev artifacts...${NC}"
    echo ""

    local scan_dirs=()
    for sd in "${SOURCE_DIRS[@]}"; do
        [ -d "$BASE_DIR/$sd" ] && scan_dirs+=("$BASE_DIR/$sd")
    done

    if [ ${#scan_dirs[@]} -eq 0 ]; then
        echo -e "${RED}No source directories found in $BASE_DIR${NC}"
        exit 1
    fi

    # Build find expression for all artifact dirs
    local find_expr=()
    for i in "${!ARTIFACT_DIRS[@]}"; do
        [ "$i" -gt 0 ] && find_expr+=("-o")
        find_expr+=("-name" "${ARTIFACT_DIRS[$i]}")
    done

    # Run find
    while IFS= read -r artifact_path; do
        # Make path relative to BASE_DIR
        local rel_path="${artifact_path#$BASE_DIR/}"

        # Check exclusion
        if is_excluded "$rel_path"; then
            continue
        fi

        # Get size
        local size_kb
        size_kb=$(du -sk "$artifact_path" 2>/dev/null | cut -f1)
        [ -z "$size_kb" ] && size_kb=0
        # Skip tiny artifacts (< 100 KB)
        [ "$size_kb" -lt 100 ] && continue

        local repo
        repo=$(get_repo_root "$rel_path")

        # Accumulate
        REPO_SIZES[$repo]=$(( ${REPO_SIZES[$repo]:-0} + size_kb ))
        if [ -n "${REPO_ARTIFACTS[$repo]:-}" ]; then
            REPO_ARTIFACTS[$repo]="${REPO_ARTIFACTS[$repo]}"$'\n'"$artifact_path"
        else
            REPO_ARTIFACTS[$repo]="$artifact_path"
        fi
    done < <(find "${scan_dirs[@]}" -type d \( "${find_expr[@]}" \) -prune 2>/dev/null)

    # Check git status for each repo
    for repo in "${!REPO_SIZES[@]}"; do
        if check_git_dirty "$repo"; then
            REPO_GIT_DIRTY[$repo]="dirty"
        else
            REPO_GIT_DIRTY[$repo]="clean"
        fi
    done
}

# --- Display table ---
display_table() {
    local total_kb=0
    local count=0

    # Sort repos by size descending
    local sorted_repos
    sorted_repos=$(for repo in "${!REPO_SIZES[@]}"; do
        echo "${REPO_SIZES[$repo]}|$repo"
    done | sort -t'|' -k1 -rn)

    if [ -z "$sorted_repos" ]; then
        echo -e "${GREEN}Nothing to clean! All artifacts are excluded or absent.${NC}"
        exit 0
    fi

    # Header
    printf "\n${BOLD}  %-4s  %-55s  %10s  %s${NC}\n" "#" "Repository" "Size" "Git"
    printf "  %-4s  %-55s  %10s  %s\n" "────" "───────────────────────────────────────────────────────" "──────────" "─────"

    local idx=1
    while IFS='|' read -r size_kb repo; do
        total_kb=$((total_kb + size_kb))
        count=$((count + 1))

        # Size color
        local sc
        if [ "$size_kb" -ge 524288 ]; then sc="$RED"
        elif [ "$size_kb" -ge 102400 ]; then sc="$YELLOW"
        else sc="$GREEN"
        fi

        # Git status
        local gs
        if [ "${REPO_GIT_DIRTY[$repo]:-clean}" = "dirty" ]; then
            gs="${YELLOW}uncommitted${NC}"
        else
            gs="${GREEN}clean${NC}"
        fi

        printf "  ${CYAN}%-4s${NC}  %-55s  ${sc}%10s${NC}  %b\n" \
            "$idx" "$repo" "$(human_size "$size_kb")" "$gs"
        idx=$((idx + 1))
    done <<< "$sorted_repos"

    printf "  %-4s  %-55s  %10s\n" "────" "───────────────────────────────────────────────────────" "──────────"
    printf "  ${BOLD}%-4s  %-55s  %10s${NC}\n" "" "TOTAL ($count repos)" "$(human_size $total_kb)"

    # Show excludes
    if [ ${#EXCLUDE_PATTERNS[@]} -gt 0 ]; then
        echo ""
        echo -e "  ${GRAY}Excluded (via .cleanignore / --exclude):${NC}"
        for p in "${EXCLUDE_PATTERNS[@]}"; do
            echo -e "    ${GRAY}- $p${NC}"
        done
    fi
    echo ""
}

# --- Delete artifacts for a specific repo ---
delete_repo_artifacts() {
    local repo="$1"
    local freed=0

    while IFS= read -r artifact_path; do
        [ -z "$artifact_path" ] && continue
        local size_kb
        size_kb=$(du -sk "$artifact_path" 2>/dev/null | cut -f1)
        [ -z "$size_kb" ] && size_kb=0

        local artifact_name
        artifact_name=$(basename "$artifact_path")
        local rel="${artifact_path#$BASE_DIR/}"

        if $DRY_RUN; then
            echo -e "    ${GRAY}[dry-run] would delete: $rel ($(human_size "$size_kb"))${NC}" >&2
        else
            rm -rf "$artifact_path" 2>/dev/null
            echo -e "    ${RED}deleted${NC}: $rel ($(human_size "$size_kb"))" >&2
        fi
        freed=$((freed + size_kb))
    done <<< "${REPO_ARTIFACTS[$repo]}"

    echo "$freed"
}

# --- Interactive select mode ---
interactive_select() {
    local sorted_repos
    sorted_repos=$(for repo in "${!REPO_SIZES[@]}"; do
        echo "${REPO_SIZES[$repo]}|$repo"
    done | sort -t'|' -k1 -rn)

    echo -e "${BOLD}Enter repo numbers to clean (space-separated), 'all', or 'q' to quit:${NC}"
    echo -e "${GRAY}Example: 1 3 5  or  all${NC}"
    echo ""
    read -r -p "> " choice

    if [ "$choice" = "q" ] || [ "$choice" = "quit" ]; then
        echo "Cancelled."
        exit 0
    fi

    local selected_repos=()
    if [ "$choice" = "all" ]; then
        while IFS='|' read -r _ repo; do
            selected_repos+=("$repo")
        done <<< "$sorted_repos"
    else
        local repo_array=()
        while IFS='|' read -r _ repo; do
            repo_array+=("$repo")
        done <<< "$sorted_repos"

        for num in $choice; do
            if [[ "$num" =~ ^[0-9]+$ ]] && [ "$num" -ge 1 ] && [ "$num" -le "${#repo_array[@]}" ]; then
                selected_repos+=("${repo_array[$((num-1))]}")
            else
                echo -e "${RED}Invalid number: $num${NC}"
            fi
        done
    fi

    if [ ${#selected_repos[@]} -eq 0 ]; then
        echo "Nothing selected."
        exit 0
    fi

    # Warn about dirty repos
    local has_dirty=false
    for repo in "${selected_repos[@]}"; do
        if [ "${REPO_GIT_DIRTY[$repo]:-clean}" = "dirty" ]; then
            has_dirty=true
            echo -e "  ${YELLOW}WARNING: $repo has uncommitted changes${NC}"
        fi
    done

    if $has_dirty && ! $FORCE; then
        echo ""
        read -r -p "Some repos have uncommitted changes. Continue? (y/N): " confirm
        if [[ "$confirm" != "y" && "$confirm" != "yes" && "$confirm" != "oui" ]]; then
            echo "Cancelled."
            exit 0
        fi
    fi

    echo ""
    local total_freed=0
    for repo in "${selected_repos[@]}"; do
        echo -e "  ${CYAN}$repo${NC} ($(human_size "${REPO_SIZES[$repo]}")):"
        local freed
        freed=$(delete_repo_artifacts "$repo")
        total_freed=$((total_freed + freed))
    done

    echo ""
    if $DRY_RUN; then
        echo -e "${BOLD}Would free: $(human_size $total_freed)${NC}"
    else
        echo -e "${GREEN}${BOLD}Freed: $(human_size $total_freed)${NC}"
    fi
}

# --- Cleanup all (with confirmation) ---
cleanup_all() {
    # Warn about dirty repos
    local dirty_repos=()
    for repo in "${!REPO_GIT_DIRTY[@]}"; do
        if [ "${REPO_GIT_DIRTY[$repo]}" = "dirty" ]; then
            dirty_repos+=("$repo")
        fi
    done

    if [ ${#dirty_repos[@]} -gt 0 ]; then
        echo -e "${YELLOW}${BOLD}WARNING: The following repos have uncommitted changes:${NC}"
        for repo in "${dirty_repos[@]}"; do
            echo -e "  ${YELLOW}- $repo${NC}"
        done
        echo ""
    fi

    if ! $FORCE && ! $DRY_RUN; then
        read -r -p "Proceed with cleanup? (y/N): " confirm
        if [[ "$confirm" != "y" && "$confirm" != "yes" && "$confirm" != "oui" ]]; then
            echo "Cancelled."
            exit 0
        fi
    fi

    echo ""
    local total_freed=0
    local sorted_repos
    sorted_repos=$(for repo in "${!REPO_SIZES[@]}"; do
        echo "${REPO_SIZES[$repo]}|$repo"
    done | sort -t'|' -k1 -rn)

    while IFS='|' read -r _ repo; do
        echo -e "  ${CYAN}$repo${NC} ($(human_size "${REPO_SIZES[$repo]}")):"
        local freed
        freed=$(delete_repo_artifacts "$repo")
        total_freed=$((total_freed + freed))
    done <<< "$sorted_repos"

    echo ""
    if $DRY_RUN; then
        echo -e "${BOLD}Would free: $(human_size $total_freed)${NC}"
    else
        echo -e "${GREEN}${BOLD}Freed: $(human_size $total_freed)${NC}"
    fi
}

# --- Help ---
show_help() {
    echo -e "${BOLD}cleanup-dev.sh${NC} — Unified dev artifact cleaner for ~/gr/"
    echo ""
    echo -e "${BOLD}USAGE${NC}"
    echo "  cleanup-dev.sh [options]"
    echo ""
    echo "  Without options: scans all repos, shows a summary table, then asks"
    echo "  for confirmation before cleaning everything (except excluded repos)."
    echo ""
    echo -e "${BOLD}OPTIONS${NC}"
    echo "  -n, --dry-run           Show what would be deleted, without deleting anything"
    echo "  -s, --select            Interactive mode: pick which repos to clean by number"
    echo "  -f, --force             Skip all confirmation prompts"
    echo "  -e, --exclude <name>    Exclude repos matching <name> (repeatable, adds to .cleanignore)"
    echo "  -l, --list-ignored      Show current .cleanignore exclusion patterns"
    echo "  -h, --help              Show this help"
    echo ""
    echo -e "  Options can be combined: ${CYAN}cleanup-dev.sh -n -s${NC} (dry-run + select)"
    echo ""
    echo -e "${BOLD}ARTIFACTS CLEANED${NC}"
    echo "  node_modules/  __pycache__/  venv/  .venv/  ven/  env/"
    echo "  build/  .dart_tool/  .gradle/  .fvm/"
    echo ""
    echo -e "${BOLD}TABLE COLUMNS${NC}"
    echo "  #       Row number (use with --select to pick repos)"
    echo "  Repo    Path relative to ~/gr/ (source/org/repo)"
    echo "  Size    Total size of cleanable artifacts in this repo"
    echo -e "  Git     ${GREEN}clean${NC} = no uncommitted changes"
    echo -e "          ${YELLOW}uncommitted${NC} = has unstaged/untracked changes (caution!)"
    echo ""
    echo -e "${BOLD}EXCLUSION (.cleanignore)${NC}"
    echo "  File: ~/gr/.cleanignore"
    echo "  One pattern per line. Any repo whose path contains the pattern is skipped."
    echo "  Lines starting with # are comments. Blank lines are ignored."
    echo ""
    echo "  The pattern is a substring match:"
    echo '    "saas-mentor-ai" excludes anything with "saas-mentor-ai" in its path.'
    echo ""
    echo -e "  Edit manually:  ${CYAN}nano ~/gr/.cleanignore${NC}"
    echo -e "  Add a repo:     ${CYAN}echo \"my-repo\" >> ~/gr/.cleanignore${NC}"
    echo -e "  View current:   ${CYAN}cleanup-dev.sh -l${NC}"
    echo ""
    echo -e "${BOLD}EXAMPLES${NC}"
    echo "  cleanup-dev.sh                                 # Scan + clean all (with confirmation)"
    echo "  cleanup-dev.sh -n                              # Preview what would be cleaned"
    echo "  cleanup-dev.sh -s                              # Pick repos to clean interactively"
    echo "  cleanup-dev.sh -n -s                           # Preview selected repos only"
    echo "  cleanup-dev.sh -e krow -e aioffers             # Exclude krow and aioffers this run"
    echo "  cleanup-dev.sh -f                              # Clean everything, no prompts"
    echo "  CLEANUP_BASE_DIR=/other/path cleanup-dev.sh    # Use a different base directory"
}

# --- Parse args ---
parse_args() {
    while [ $# -gt 0 ]; do
        case "$1" in
            -n|--dry-run)   DRY_RUN=true ;;
            -f|--force)     FORCE=true ;;
            -s|--select)    SELECT_MODE=true ;;
            -e|--exclude)
                shift
                [ $# -eq 0 ] && { echo -e "${RED}--exclude requires an argument${NC}"; exit 1; }
                EXTRA_EXCLUDES+=("$1")
                ;;
            -l|--list-ignored)
                load_cleanignore
                echo -e "${BLUE}Excluded patterns (from $CLEANIGNORE_FILE):${NC}"
                if [ ${#EXCLUDE_PATTERNS[@]} -eq 0 ]; then
                    echo "  (none)"
                else
                    for p in "${EXCLUDE_PATTERNS[@]}"; do
                        echo "  - $p"
                    done
                fi
                exit 0
                ;;
            -h|--help)  show_help; exit 0 ;;
            *)
                echo -e "${RED}Unknown option: $1${NC}"
                show_help
                exit 1
                ;;
        esac
        shift
    done
}

# --- Main ---
main() {
    parse_args "$@"
    load_cleanignore

    if $DRY_RUN; then
        echo -e "${YELLOW}${BOLD}=== DRY RUN ===${NC}"
        echo ""
    fi

    scan_artifacts
    display_table

    if $SELECT_MODE; then
        interactive_select
    else
        cleanup_all
    fi
}

main "$@"
