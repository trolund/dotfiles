# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Make Homebrew tools available in new shells on either Mac architecture.
if ! command -v brew >/dev/null 2>&1; then
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
fi

typeset -U path PATH fpath
# Only persist shell settings, never source the repository's private .env here.
if [[ -r "$HOME/.config/dotfiles/settings.zsh" ]]; then
  source "$HOME/.config/dotfiles/settings.zsh"
fi
_dotfiles_brew_prefix=${HOMEBREW_PREFIX:-}
if [[ -z $_dotfiles_brew_prefix ]] && command -v brew >/dev/null 2>&1; then
  _dotfiles_brew_prefix=$(brew --prefix)
fi
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [[ -n $_dotfiles_brew_prefix ]]; then
  if [[ -s "$_dotfiles_brew_prefix/opt/nvm/nvm.sh" ]]; then
    source "$_dotfiles_brew_prefix/opt/nvm/nvm.sh"
  fi
  if [[ -x "$_dotfiles_brew_prefix/opt/openjdk/libexec/openjdk.jdk/Contents/Home/bin/java" ]]; then
    export JAVA_HOME="${JAVA_HOME:-$_dotfiles_brew_prefix/opt/openjdk/libexec/openjdk.jdk/Contents/Home}"
    path=("$JAVA_HOME/bin" $path)
  fi
fi
unset _dotfiles_brew_prefix
path=("$HOME/.console-ninja/.bin" $path "$HOME/.dotnet/tools")
# Prefer the SDKs managed by dotnetup, retaining system dotnet until setup runs.
path=("$HOME/.dotnetup" $path)
if [[ -x "$HOME/.dotnetup/dotnet/dotnet" ]]; then
  export DOTNET_ROOT="$HOME/.dotnetup/dotnet"
  path=("$DOTNET_ROOT" $path)
fi
export DEFAULT_USER=$USER
export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH/custom}"
ZSH_THEME="powerlevel10k/powerlevel10k"
POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true

# Add completion definitions before Oh My Zsh initializes completion.
if [[ -d "$ZSH_CUSTOM/plugins/zsh-completions/src" ]]; then
  fpath=("$ZSH_CUSTOM/plugins/zsh-completions/src" $fpath)
fi
# fzf is initialized once by its Oh My Zsh plugin; highlighting stays last.
plugins=(
  dotnet docker-compose history iterm2 macos npm aliases cp z fzf
  zsh-autosuggestions zsh-history-substring-search zsh-syntax-highlighting
)
if [[ -r "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

# Replace earlier versions of these managed aliases with argument-safe functions.
unalias sn sc code mkcd emptytrash togglehidden darkmode quitfinder 2>/dev/null || true
if [[ ${aliases[wget]-} == 'curl -O' ]]; then unalias wget; fi
if [[ ${aliases[netstat]-} == 'netstat -s' ]]; then unalias netstat; fi

# Add custom aliases
alias zshconfig='code ~/.zshrc'
alias ohmyzsh='code ~/.oh-my-zsh'
alias zshreload='source ~/.zshrc'
alias zshupdate='upgrade_ohmyzsh'
alias zshplugins='code "$ZSH_CUSTOM/plugins"'
alias zshthemes='code "$ZSH_CUSTOM/themes"'
# Preserve selected paths containing spaces; cancellation opens nothing.
_dotfiles_open_selected() {
  local editor=$1 selection
  selection=$(fzf -m --preview 'bat --color=always -- {}') || return
  [[ -n $selection ]] || return 0
  local -a files=("${(@f)selection}")
  command "$editor" -- "${files[@]}"
}
function sn { _dotfiles_open_selected nvim; }
function sc { _dotfiles_open_selected code; }
alias cf='cd "${CODE_DIRECTORY:-$HOME/Documents/Code}"'
alias c='clear'
alias ll='ls -la'
alias lh='ls -lh'
alias la='ls -A'
alias home='cd ~'
alias b='cd ..'
alias bb='cd ../..'
alias bbb='cd ../../..'
alias back='cd ..'
alias finder='open .'
# Default to the current folder while preserving explicit file arguments.
function code {
  if (( $# )); then
    command code "$@"
  else
    command code .
  fi
}
alias ports='sudo lsof -i -P -n | grep LISTEN'
alias duh='du -h -d 1 | sort -hr'
alias dfh='df -h'
alias largest='find . -type f -exec du -h {} + | sort -rh | head -n 10'
alias myip="curl -s https://ipinfo.io/ip"
alias flushdns='sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder'
alias wifi='networksetup -getairportnetwork en0'
alias macversion='sw_vers'
alias sleepmac='pmset sleepnow'
alias shutdown='sudo shutdown -h now'
alias restart='sudo shutdown -r now'
alias battery='pmset -g batt'
alias temp="sudo powermetrics --samplers smc | grep -i 'CPU die temperature'"
alias activity='open -a "Activity Monitor"'
alias meminfo='vm_stat'
alias now='date "+%Y-%m-%d %H:%M:%S"'
alias clast='fc -ln -1 | pbcopy'
function mkcd { mkdir -p -- "$1" && cd -- "$1"; }
alias copy='pbcopy'
alias paste='pbpaste'
alias serve='python3 -m http.server 8000'
alias desktop='cd ~/Desktop && open .'
alias openf='open'
alias prefs='open /System/Library/PreferencePanes/'
alias psaux='ps aux | less'
alias hwinfo='system_profiler SPHardwareDataType'
alias apps='ls /Applications/'
alias syslogs='open /var/log/system.log'
alias services='launchctl list'
alias cal='cal -h'
alias pubip='dig +short myip.opendns.com @resolver1.opendns.com'
alias airdrop='defaults write com.apple.NetworkBrowser BrowseAllInterfaces 1'
alias netstats='netstat -s'
alias flushram='sudo purge'
alias reindex='sudo mdutil -E /'
alias nosleep='caffeinate'
alias iterm='open -a iTerm'
alias term='open -a Terminal'
alias cliphist='pbpaste > ~/clipboard-history.txt'
alias dev='npm run dev'
alias audiomode='SwitchAudioSource -s "Internal Speakers"'
alias btstatus='system_profiler SPBluetoothDataType | grep "State"'
function darkmode { osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to not dark mode'; }
alias cpuinfo='top -l 1 -s 0 | grep "CPU usage"'
alias topcpu='ps -eo pcpu,pid,user,args | sort -k 1 -r | head -10'
alias topmem='ps -eo pmem,pid,user,args | sort -k 1 -r | head -10'
alias speedtest='networkQuality'
alias count='ls | wc -l'
alias copyssh='pbcopy < ~/.ssh/id_ed25519.pub'
alias trash='open ~/.Trash'
function emptytrash {
  local -a entries=("$HOME"/.Trash/*(DN))
  (( ${#entries} )) || return 0
  read -q 'REPLY?Permanently empty the Trash? [y/N] ' || { print; return 1; }
  print
  command rm -rf -- "${entries[@]}"
}
alias showfiles='defaults write com.apple.finder AppleShowAllFiles -bool true && killall Finder'
alias hidefiles='defaults write com.apple.finder AppleShowAllFiles -bool false && killall Finder'
function togglehidden {
  local current
  current=$(defaults read com.apple.finder AppleShowAllFiles 2>/dev/null) || current=0
  if [[ $current == 1 || $current == true || $current == YES ]]; then
    defaults write com.apple.finder AppleShowAllFiles -bool false
  else
    defaults write com.apple.finder AppleShowAllFiles -bool true
  fi
  killall Finder
}
alias curlh='curl -I'
alias diskspace='df -h'
alias restartfinder='killall Finder'
alias restartdock='killall Dock'
alias restarttouchbar='pkill "Touch Bar agent"'
alias console='open -a Console'
function quitfinder { osascript -e 'tell application "Finder" to quit'; }
alias restartspotlight='killall mds'
alias diskutility='open -a "Disk Utility"'
alias kernellogs='dmesg | tail -50'
alias cleardns='sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder'
alias runningapps='ps -eo comm | grep -vE "^\[" | sort | uniq'
alias launchpad='open -a Launchpad'
alias refreshlaunchpad='defaults write com.apple.dock ResetLaunchPad -bool true; killall Dock'
alias safari='open -a Safari'
alias chrome='open -a "Google Chrome"'
alias firefox='open -a Firefox'
alias audioin='SwitchAudioSource -a -t input'
alias audioout='SwitchAudioSource -a -t output'
alias ejectall='drutil eject'
alias restartaudio='sudo killall coreaudiod'
alias textedit='open -a TextEdit'
alias contacts='open -a Contacts'
alias calendar='open -a Calendar'
alias messages='open -a Messages'
alias extip='curl https://ipinfo.io/ip'
alias dnslookup='dig +short'
alias netinfo='ifconfig -a'
alias sysinfo='system_profiler SPSoftwareDataType'
alias syswatch='tail -f /var/log/system.log'
alias rider='open -a /Applications/Rider.app'


# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
