# Manual settings

## Permissions and applications

Slack and Microsoft Teams are installed through Homebrew casks without a Mac App Store sign-in. Grant Hammerspoon Accessibility access in System Settings so its window shortcuts work.

## Docker and development tools

Open Docker Desktop after installation and complete its first-launch setup, including its Docker context and Compose plugin configuration. Wait until its engine is running before using containers or VS Code Dev Containers. The Docker and Compose command-line tools remain managed by Homebrew; the Desktop cask does not replace their links. Setup installs the application without starting containers or changing your active Docker context. If you already use a remote engine, keep that context.

New terminals load Homebrew's nvm and set `NVM_DIR` to `~/.nvm` unless you already selected another location. Homebrew Node remains available; use `nvm install` with your project's `.nvmrc` when you need its specific version. See [Homebrew's nvm instructions](https://formulae.brew.sh/formula/nvm).

Setup registers Homebrew OpenJDK with macOS when `/Library/Java/JavaVirtualMachines/openjdk.jdk` is absent, preserving any existing registration. New terminals set `JAVA_HOME` to Homebrew OpenJDK unless it is already set. IDEs with a custom JDK selection may still need that path selected in their preferences. See [Homebrew's Java instructions](https://formulae.brew.sh/formula/openjdk).

## Editor preferences and account access

ESLint, Prettier, and Tailwind CSS IntelliSense are installed from `Brewfile`. Keep the corresponding libraries and configuration in each project; the extensions do not configure projects automatically. Use pnpm for repositories that select it through their package-manager configuration and lockfile.

In VS Code, select **Accounts → Turn on Settings Sync** and sign in to your existing account. Restore settings, keyboard shortcuts, snippets, and profiles, reviewing merge choices before replacing local preferences. Extensions are already installed from `Brewfile`. See [Settings Sync](https://code.visualstudio.com/docs/configure/settings-sync).

For GitHub CLI access, run `gh auth login`, then `gh auth status`. This is separate from registering your SSH public key below. Setup never signs in on your behalf.

If your projects use private NuGet feeds, restore the feed configuration and install the credential provider required by your organization. Complete its interactive sign-in during the first restore. Keep tokens and credential-bearing NuGet configuration outside this repository.

After opening a new terminal and completing these steps, run `bash /path/to/dotfiles/doctor.sh`. It reports missing tools, stopped Docker engines, and missing GitHub authentication without installing software, starting containers, or printing credentials. It returns a nonzero exit code when a check needs attention. Private-feed access, Settings Sync, and macOS permissions remain manual checks.

Ghostty settings are copied from `ghostty/config.ghostty` during shell setup. Restart Ghostty or press Command + Shift + Comma to reload the configuration.

## Local HTTPS certificates

`mkcert` is installed but does not automatically add a certificate authority to your trust stores. When a project needs local HTTPS, run `mkcert -install` once, then generate a certificate with `mkcert localhost 127.0.0.1 ::1` from a private local certificate directory. Configure the project's development server to use the generated certificate and key. Keep private keys and the local CA out of source control; never share the CA private key. See [mkcert's instructions](https://github.com/FiloSottile/mkcert) for browser-specific setup, including Firefox.

## Reload the shell and prompt

Open a new terminal after setup, or run the following from **Zsh**:

```zsh
source ~/.zshrc
```

The installer does not source Zsh configuration from Bash. Change the maintained shell settings in the repository's `.zsh`, then rerun `shell-setup.sh`.

To customize Powerlevel10k:

```zsh
p10k configure
```

An existing `~/.p10k.zsh` is preserved on reruns. To use the repository version instead, back up your personal file and copy the repository's `.p10k.zsh` to that location.

## tmux plugins

Start tmux and press `Ctrl+S`, followed by capital `I`, to install its configured plugins through TPM. The prefix is `Ctrl+S`; press the prefix followed by `r` to reload settings. If your terminal intercepts `Ctrl+S` as flow control, run `stty -ixon` in that terminal or choose a different tmux prefix.

## GitHub SSH

Setup reuses a complete `~/.ssh/id_ed25519` key pair. If you choose SSH setup, the public key is copied to the clipboard. Add it to [GitHub SSH settings](https://github.com/settings/ssh/new) if it is not already registered.

Existing SSH hosts and keys are retained. An incomplete pair stops setup so you can restore the matching key rather than overwrite it.

## Hammerspoon AI helper

In the Hammerspoon Console, save your API key once:

```lua
hs.settings.set("AiHelper.apiKey", "paste-your-key-here")
hs.reload()
```

Keep the actual key out of this repository. The AI helper stays inactive until a key is saved; the window manager works independently. To disable the helper, clear its saved key in the Console:

```lua
hs.settings.clear("AiHelper.apiKey")
hs.reload()
```

Setup preserves existing Spoons. Updating them is a separate manual operation so reruns do not replace local Spoon customizations.
