# =============================
# Tap and prerequisites
# =============================

# Homebrew Bundle and the standard formula/cask catalog are built in.

# =============================
# Fonts
# =============================

cask "font-fira-code"      # Fira Code font for programming
cask "font-fira-mono"      # Fira Mono font for terminal
cask "font-jetbrains-mono"  # JetBrains Mono font for programming
cask "font-roboto-mono"     # Roboto Mono font for programming
cask "font-source-code-pro" # Source Code Pro font for programming

# =============================
# Command Line Tools
# =============================

brew "git"                 # Version control system
brew "python3"             # Python 3 for scripting and development
brew "openjdk"             # OpenJDK for Java development
brew "maven"               # Apache Maven for Java project management
brew "node"                # Node.js runtime
brew "safe-chain"          # Malware protection for package managers
# npm is included with node.
brew "nvm"                 # Node Version Manager
brew "pnpm"                # Package manager for projects using pnpm
brew "mkcert"              # Local HTTPS development certificates
brew "fzf"                 # Fuzzy finder for command line
brew "htop"                # Interactive process viewer
brew "wget"                # Download files from the web
brew "curl"                # Transfer data with URLs
brew "tmux"                # Terminal multiplexer
# neofetch is no longer available in the standard Homebrew catalog.
brew "neovim"              # Used by the sn file picker
brew "switchaudio-osx"     # Used by audio device aliases
brew "bat"                 # Modern replacement for `cat` with syntax highlighting
brew "jq"                  # Command-line JSON processor
brew "tree"                # Display directory structure as a tree
brew "watch"               # Run a command at regular intervals
brew "tlrc"                # Simplified man pages from the community
brew "docker"              # Docker for containerization
brew "docker-compose"      # Manage multi-container Docker apps
brew "mas"                 # Mac App Store CLI
brew "gh"                  # GitHub CLI for managing GitHub repositories
brew "ripgrep"             # Fast code searching with rg
brew "fd"                  # Convenient file searching
brew "shellcheck"          # Shell script linting used by validation
brew "lua"                 # Lua interpreter and compiler for Hammerspoon checks
brew "git-delta"           # Syntax highlighting for Git diffs
brew "shfmt"               # Bash script formatting
# brew "exa"                 # Modern replacement for `ls` with icons and colors

# =============================
# GUI Applications
# =============================

## Install Homebrew Cask applications
cask "vlc" # VLC media player for playing various media formats
cask "slack" # Slack for team communication
cask "firefox" # Firefox web browser
cask "google-chrome"
cask "ngrok"
cask "macs-fan-control"
# .NET SDKs 8–11 are managed by dotnet-setup.sh using dotnetup.
cask "visual-studio-code"
cask "rider"
# cask "intellij-idea"
cask "jetbrains-toolbox"
cask "postman"
cask "private-internet-access"
cask "ghostty"
# Keep the Homebrew CLI above; avoid conflicting /usr/local/bin links on Intel.
cask "docker-desktop", args: { binaries: false }
# Go2Shell is disabled by Homebrew; use the finder/term aliases instead.
cask "monitorcontrol"
cask "hammerspoon"
# cask "nikitabobko/tap/aerospace"

## Install Mac App Store applications
# 'mas install' requires the app id, which can be found by running 'mas search <app_name>'
# mas "The Unarchiver", id: 425424353
mas "Slack", id: 803453959
mas "Microsoft Teams", id: 1417478133
# mas "Microsoft OneDrive", id: 823766827 
# mas "Magnet", id: 441258766

## Install Visual Studio Code extensions
# 'vscode --install-extension' requires the extension id, which can be found by running 'code --list-extensions'
vscode "ms-dotnettools.csharp"
vscode "ms-dotnettools.csdevkit"
vscode "ms-dotnettools.dotnet-interactive-vscode"
vscode "ms-dotnettools.vscode-dotnet-pack"
vscode "ms-dotnettools.vscode-dotnet-runtime"
vscode "ms-dotnettools.vscodeintellicode-csharp"
vscode "ms-playwright.playwright"
vscode "yzhang.markdown-all-in-one"
vscode "streetsidesoftware.code-spell-checker"
vscode "ionide.ionide-fsharp"
vscode "sharat.vscode-brewfile"
vscode "adrianwilczynski.csharp-to-typescript"
vscode "ms-vscode-remote.remote-containers"
vscode "github.vscode-github-actions"
vscode "tamasfe.even-better-toml"
vscode "nguyenngoclong.terminal-keeper"
vscode "blazejkustra.react-compiler-marker"
vscode "dbaeumer.vscode-eslint"
vscode "esbenp.prettier-vscode"
vscode "bradlc.vscode-tailwindcss"
