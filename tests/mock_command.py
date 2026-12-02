"""Commands for isolated setup tests. No command forwards to the host system."""
import json
import os
from pathlib import Path
import subprocess
import shutil
import sys

name = Path(sys.argv[0]).name
args = sys.argv[1:]
state = Path(os.environ["TEST_STATE"])
with (state / "calls.jsonl").open("a") as log:
    log.write(json.dumps([name, *args]) + "\n")
if os.environ.get("TEST_FAIL") in {name, name + ":" + (args[0] if args else "")}:
    sys.exit(42)

if name == "uname":
    print(os.environ.get("TEST_OS", "Darwin") if args == ["-s"] else os.environ.get("TEST_ARCH", "x86_64"))
elif name == "sudo":
    if args in [["mkdir", "-p", "/Library/Java/JavaVirtualMachines"]] or (
            args[:2] == ["ln", "-s"] and args[-1] == "/Library/Java/JavaVirtualMachines/openjdk.jdk"):
        sys.exit(0)  # Never write system-wide Java registration during tests.
    if args != ["-v"]:
        sys.exit(subprocess.call(args))
elif name == "brew" and args == ["--prefix"]:
    print(os.environ["TEST_BREW_PREFIX"])
elif name in {"xcode-select", "xcrun"}:
    if args == ["--install"]:
        if os.environ.get("TEST_CLT_INSTALL") == "ready":
            (state / "clt-ready").touch()
    elif os.environ.get("TEST_CLT", "ready") != "ready" and not (state / "clt-ready").exists():
        sys.exit(1)
    else:
        print("/test/developer/tools")
elif name == "arch":
    sys.exit(0 if os.environ.get("TEST_ROSETTA", "ready") == "ready" or (state / "rosetta-ready").exists() else 1)
elif name == "softwareupdate":
    if "--install-rosetta" in args:
        (state / "rosetta-ready").touch()
elif name == "git" and args and args[0] == "clone":
    target = Path(args[-1])
    target.mkdir(parents=True)
    (target / ".git").mkdir()
    if "ohmyzsh/ohmyzsh" in args[-2]:
        (target / "oh-my-zsh.sh").write_text('print -r -- "${plugins[*]}" > "$TEST_STATE/loaded-plugins"\n')
    if "romkatv/powerlevel10k" in args[-2]:
        (target / "powerlevel10k.zsh-theme").write_text("# fixture\n")
    for repository, spoon in [("window-manager-spoon", "WindowManager"), ("llm-spoon", "AiHelper")]:
        if repository in args[-2]:
            (target / (spoon + ".spoon")).mkdir()
            (target / (spoon + ".spoon") / "init.lua").write_text("-- fixture\n")
elif name == "dotnetup" and args[:2] == ["sdk", "install"]:
    target = Path(args[args.index("--install-path") + 1])
    target.mkdir(parents=True, exist_ok=True)
    shutil.copy2(sys.argv[0], target / "dotnet")
elif name == "dotnet" and args == ["--list-sdks"]:
    print(os.environ.get("TEST_SDK_VERSIONS", "8.0.416\n9.0.308\n10.0.103\n11.0.100"))
elif name == "dotnet" and args[:1] == ["tool"]:
    if Path(sys.argv[0]).parent != Path(os.environ["HOME"]) / ".dotnetup/dotnet":
        sys.exit("Global tools must use the managed SDK installation.")
    if args[:2] == ["tool", "list"]:
        print(os.environ.get("TEST_DOTNET_LIST", "Package Id  Version  Commands\n--------------------------------"))
elif name == "curl" and args[-1:] == ["https://aka.ms/dotnetup/get-dotnetup.sh"]:
    print('mkdir -p "$HOME/.dotnetup"\ncp "$TEST_STATE/mock-command" "$HOME/.dotnetup/dotnetup"\nchmod +x "$HOME/.dotnetup/dotnetup"')
elif name == "tmux" and args == ["info"]:
    sys.exit(1)
elif name == "defaults":
    if args[0] == "read":
        print("1")
    elif args[0] == "export":
        Path(args[-1]).write_text("fixture backup")
elif name == "killall":
    sys.exit(1)  # An absent Dock/Finder process is expected, not fatal.
elif name == "ssh-keygen":
    target = Path(args[args.index("-f") + 1])
    target.write_text("fixture-private-key")
    Path(str(target) + ".pub").write_text("fixture-public-key")
elif name == "ssh-agent":
    print("SSH_AUTH_SOCK=/nonexistent-dotfiles-test-agent; export SSH_AUTH_SOCK;")
elif name == "code":
    pass
elif name == "fzf":
    print(os.environ.get("TEST_SELECTION", ""), end="")
    sys.exit(int(os.environ.get("TEST_FZF_STATUS", "0")))
