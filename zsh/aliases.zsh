# General aliases
alias h='history'
alias c='clear'
alias ll='ls -alF'
alias zshreload="source $HOME/.zshrc"
alias gogr='cd $HOME/gr'
alias gohome='cd $HOME/'
alias godotfiles="cd $HOME/gr/github/bwnyasse/dotfiles"

# Docker
alias ls-containers="docker ps --format 'table {{.ID}}\t{{.Names}}\t{{.RunningFor}}\t{{.Status}}'"

# Git
alias gs='git status'
alias gst='git status'
alias gpr='git pull --rebase'
alias gl='git log --pretty=oneline --abbrev-commit'
alias gf='git fetch; git fetch --tags'
alias gitchmodexec='git update-index --chmod=+x'
alias gsetorigin='git remote set-url origin '
alias gcleancache='git rm --cached -r . && git reset --hard'
alias gitcredentialhelper='git config --global credential.helper "cache --timeout=3600"'
alias rv='review'

# iTerm2 CLI session snapshot, restore & Zed sync
alias iterm-save='$HOME/gr/github/bwnyasse/dotfiles/scripts/iterm2-sessions save'
alias iterm-list='$HOME/gr/github/bwnyasse/dotfiles/scripts/iterm2-sessions list'
alias iterm-restore='$HOME/gr/github/bwnyasse/dotfiles/scripts/iterm2-sessions restore'
alias iterm-zed='$HOME/gr/github/bwnyasse/dotfiles/scripts/iterm2-sessions zed'

# Disk & repository maintenance
alias dev-clean='$HOME/gr/github/bwnyasse/dotfiles/scripts/cleanup-dev.sh'
alias dev-audit='$HOME/gr/github/bwnyasse/dotfiles/scripts/audit-storage.sh'
alias dev-projects='$HOME/gr/github/bwnyasse/dotfiles/scripts/analyze-projects.sh'
