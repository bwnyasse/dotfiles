# Disk & Repository Maintenance (`scripts/`)

Callable from any directory via Zsh aliases in `zsh/aliases.zsh`.

| Alias | Script | Purpose |
|---|---|---|
| `dev-clean` | `scripts/cleanup-dev.sh` | Clean dev artifacts (`node_modules`, `.venv`, `build`, `.dart_tool`, `.gradle`, `.fvm`) under `~/gr/` with `--dry-run`, `--select`, Git dirty warnings, and `~/gr/.cleanignore` |
| `dev-audit` | `scripts/audit-storage.sh` | Read-only macOS storage breakdown (Docker, Ollama, `~/.claude`/`~/.gemini`, Xcode, Android, caches, dev artifacts) saved to `~/gr/audit-storage-results.txt` |
| `dev-projects` | `scripts/analyze-projects.sh` | Analyze Git repos under `~/gr/` by size, last activity, dirty status, and branch (`-o` for repos inactive > 6 months, `-s` for summary) |

## Common Usage

```zsh
dev-audit                  # Full read-only disk usage audit
dev-clean -n               # Preview cleanable dev artifacts without deleting
dev-clean -s               # Pick which repos to clean interactively
dev-clean -l               # Show exclusion patterns from ~/gr/.cleanignore
dev-projects -o            # List Git projects inactive for > 6 months
dev-projects -s            # Global summary per source directory
```

Keep machine-local exclusions in `~/gr/.cleanignore` (one substring pattern per line, not committed to Git).
