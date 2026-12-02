# macOS dotfiles

Personal macOS settings, applications, and shell configuration. Setup stops at the first failed step and can be rerun after the problem is resolved.

## Before setup

Use a normal administrator account on macOS, with an internet connection. Review `Brewfile` and `settings-macos.sh` before applying your preferences. Sign in to the Mac App Store to install Slack and Microsoft Teams. Local containers use [Docker Desktop](https://formulae.brew.sh/cask/docker-desktop); review its terms and system requirements before setup.

Clone this repository, then prepare the local settings file in its root:

```bash
cp .env.sample .env
chmod 600 .env
```

Edit all five settings in `.env`. It is an ignored, trusted Bash configuration file; quote values containing spaces. `CODE_DIRECTORY` must be an absolute path (the sample expands `$HOME`), `MACHINE_NAME` must be a hostname of 1–63 letters, digits, or hyphens, and `DOCK_SIZE` must be between 1 and 128. Keep credentials out of tracked files.

## Run setup

```bash
bash main.sh
```

The script validates local settings before requesting administrator access. It installs applications, applies macOS preferences, configures the shell, sets Git identity, and installs Hammerspoon Spoons. It asks before macOS updates and SSH setup. When Command Line Tools need installing, complete Apple's installer before continuing; setup checks that the tools actually work.

Each script can also run independently, including from another working directory:

```bash
bash /path/to/dotfiles/shell-setup.sh
```

Shell setup requires `.env` too. It persists only `CODE_DIRECTORY` in `~/.config/dotfiles/settings.zsh`, so `cf` uses your chosen directory in new terminals without loading the private `.env` file.

A failed step returns a nonzero exit code and the main script does not report success. Fix the reported problem and rerun. Setup does not roll back steps that already succeeded. Some macOS preferences require a logout or restart, and preference support varies by macOS version.

## Configuration and reruns

| Repository source | Installed configuration | Existing personal settings |
| --- | --- | --- |
| `.zsh` | `~/.config/dotfiles/zshrc.zsh` | One loader is appended to `.zshrc`; its contents are retained. |
| `.p10k.zsh` | `~/.p10k.zsh` | An existing prompt configuration is left unchanged. |
| `.tmux.conf` | `~/.config/dotfiles/tmux.conf` | One loader is appended to `.tmux.conf`; its contents are retained. |
| `ghostty/config.ghostty` | `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` | A changed configuration is backed up before replacement. |
| `hammerspoon/init.lua` | `~/.hammerspoon/dotfiles.lua` | One loader is appended to `~/.hammerspoon/init.lua`; its contents are retained. |

Edit `.zsh` in this repository and rerun `shell-setup.sh` to apply changes. It is the single maintained shell configuration. Oh My Zsh initializes completion, plugins, and the theme. Completion definitions are added before initialization; one syntax highlighter is loaded last. `sn` opens selected files in Neovim and `sc` opens them in VS Code.

Changed managed files and startup files receive unique adjacent `*.backup.*` copies before modification. Identical files are not copied again. Managed destinations must be regular files; setup stops rather than overwrite symlinks. Existing Spoon installations, SSH key pairs, and GitHub SSH host settings are retained. Other SSH hosts are never replaced. Homebrew updates packages listed in `Brewfile`; already installed .NET tools are skipped.

Application setup runs `safe-chain setup` after Homebrew installs the packages. Open a new terminal afterward to load Safe Chain's package-manager protection. Setup stops if Safe Chain activation fails.

New terminals also load nvm and configure Homebrew Java, preserving an existing `NVM_DIR` or `JAVA_HOME`. Application setup registers the JDK for macOS discovery without replacing existing Java registrations. Open Docker Desktop once to finish its setup. Editor preferences use VS Code Settings Sync; GitHub authentication and private NuGet feed access are manual steps described in [Manual-steps.md](Manual-steps.md).

Startup files retained from older setup versions may still contain earlier plugin-loading commands. Review them for duplicate initialization when migrating; their original contents are preserved in the adjacent backup. Keep personal overrides after the managed loader if they should take precedence.

Hammerspoon's AI helper activates only when a key is saved in its settings. Setup never writes a placeholder over an existing key. See [Manual-steps.md](Manual-steps.md) for activation, permissions, and tmux plugins.

## .NET SDKs

`dotnet-setup.sh` uses Microsoft's [dotnetup](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnetup/) to install and track the `8.0`, `9.0`, `10.0`, and `11.0` SDK channels together. It runs during application setup and can be run independently:

```bash
bash dotnet-setup.sh
```

Rerunning it refreshes each requested channel to its latest available SDK and checks that all four families are installed. These explicit channels retain the requested major versions when newer .NET majors are released. Updates happen when you run setup; no background schedule is configured.

The manager is bootstrapped from Microsoft's checksum-verifying installer when missing. SDKs live in `~/.dotnetup/dotnet`, separately from existing system SDKs. Setup does not uninstall system .NET or change other projects' `global.json` files. The maintained Zsh configuration sets `DOTNET_ROOT` and puts this managed installation first on `PATH`; open a new terminal after shell setup. Global tools are installed using that same managed SDK.

Verify from the configured shell:

```bash
dotnet --list-sdks
dotnetup list
```

`dotnetup` is currently a public preview. IDEs launched outside your shell may need their .NET executable path set to `~/.dotnetup/dotnet/dotnet`. `dotnetup update --install-path "$HOME/.dotnetup/dotnet"` updates tracked components in this installation; rerunning `dotnet-setup.sh` also restores any missing required channel.

## Cleanup

Cleanup is separate from setup. It only cleans Homebrew packages and its download cache. Downloads, Desktop, Trash, application logs, and application caches are left alone.

```bash
bash clean-up.sh             # Preview only
bash clean-up.sh --apply     # Preview, then require the exact confirmation CLEAN
```

The shell's `emptytrash` function separately asks for confirmation before permanently removing Trash contents.

## Validation

After setup, open a new terminal and check the actual machine:

```bash
bash /path/to/dotfiles/doctor.sh
```

This read-only check reports tool, SDK, shell configuration, Docker engine, and GitHub authentication readiness. It returns a nonzero exit code for checks needing attention and suppresses command output to avoid exposing account details. It does not sign in, install software, or run containers. Settings Sync, private NuGet feed access, and Hammerspoon permissions need manual verification.

Run checks without installing applications or changing your real configuration:

```bash
bash tests/check.sh
```

Checks require Python 3, Bash, Zsh, Ruby, and Lua (`lua` and `luac`). ShellCheck is used when available and required in GitHub Actions. The behavior tests use a temporary home, synthetic settings, and mock system commands. They cover failure handling, fresh setup, reruns, paths with spaces, backups, SSH preservation, Hammerspoon key handling, and cleanup confirmation. Real Homebrew installation and macOS preference effects still need verification on a Mac.

## Package maintenance

The tldr client uses `tlrc`. .NET SDKs are managed by `dotnetup` instead of a Homebrew cask; `format` and `watch` ship with the SDKs. Go2Shell, neofetch, Copilot Labs, and Azure Account are no longer installed by default. Archived `try-convert` and NuKeeper are excluded from automatic installation. An existing legacy `dotnet-outdated` installation is retained to avoid a command conflict; migrate it manually to `dotnet-outdated-tool` if desired.

The installer does not uninstall existing tools automatically.

Upstream references: [Homebrew installation](https://docs.brew.sh/Installation), [Homebrew Bundle](https://docs.brew.sh/Brew-Bundle-and-Brewfile), [GitHub SSH setup](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/generating-a-new-ssh-key-and-adding-it-to-the-ssh-agent), [Go2Shell status](https://formulae.brew.sh/cask/go2shell), [Copilot Labs retirement](https://githubnext.com/projects/copilot-labs/), [Azure Account deprecation](https://github.com/microsoft/vscode-azure-account/issues/964), and [dotnet-outdated installation](https://github.com/dotnet-outdated/dotnet-outdated#installation).
