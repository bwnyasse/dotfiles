# Git & SSH (`gitconfig/`, `ssh/config`)

## Git Multi-Context Profiles

`~/.gitconfig` includes `gitconfig/gitconfig-template`, which sets shared defaults (`delta` pager with syntax highlighting & line numbers, `fetch.prune`, `diff.algorithm = histogram`, `diff.colorMoved`, `rerere`) and selects identity, SSH key, and GPG signing key automatically based on repository directory under `~/gr/`:

| Directory | Profile | GPG Signing |
|---|---|---|
| `~/gr/github/` | `gitconfig/gitconfig-github` | Yes |
| `~/gr/gitlab/` | `gitconfig/gitconfig-gitlab` | Yes |
| `~/gr/bitbucket/` | `gitconfig/gitconfig-bitbucket` | No |
| `~/gr/bitbucket_oloodi/` | `gitconfig/gitconfig-bitbucket-oloodi` | Yes |
| `~/gr/cloud-source/` | `gitconfig/gitconfig-cloud-source` | No |

## Global Git Ignore

`gitconfig/ignore` is symlinked to `~/.config/git/ignore` and ignores macOS artifacts (`.DS_Store`) and local AI CLI files (`**/.claude/settings.local.json`, `**/.claude/*.local.md`, `**/CLAUDE.local.md`, `**/.antigravitycli/`) across all repositories.

## SSH Config

`ssh/config` is symlinked to `~/.ssh/config` with `600` permissions enforced automatically by `./scripts/sync.sh`. Private keys (`~/.ssh/id_*`) are never stored in this repository.
