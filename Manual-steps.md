# Manual settings

## Permissions and applications

Sign in to the Mac App Store before setup installs Magnet. Grant Hammerspoon Accessibility access in System Settings so its window shortcuts work.

Ghostty settings are copied from `ghostty/config.ghostty` during shell setup. Restart Ghostty or press Command + Shift + Comma to reload the configuration.

Magnet preferences:

![Magnet settings](assets/magnet-settings.png)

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
