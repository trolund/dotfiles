"""Exercise setup behavior with a temporary home and mock external commands."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class SetupTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="dotfiles tests ")
        self.addCleanup(self.temporary.cleanup)
        self.base = Path(self.temporary.name)
        self.repo = self.base / "repository with spaces"
        self.repo.mkdir()
        for name in ["main.sh", "utils.sh", "install-apps-macos.sh", "dotnet-setup.sh", "settings-macos.sh",
                     "shell-setup.sh", "git-setup.sh", "clean-up.sh", "doctor.sh", "Brewfile", "ghostty",
                     ".zsh", ".p10k.zsh", ".tmux.conf", "hammerspoon"]:
            source = ROOT / name
            if source.is_dir():
                shutil.copytree(source, self.repo / name)
            else:
                shutil.copy2(source, self.repo / name)
        self.home = self.base / "home with spaces"
        self.home.mkdir()
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.state = self.base / "state"
        self.state.mkdir()
        mock = "#!" + sys.executable + "\n" + (ROOT / "tests/mock_command.py").read_text()
        (self.state / "mock-command").write_text(mock)
        for name in ["uname", "sudo", "git", "xcode-select", "xcrun", "arch", "softwareupdate",
                     "brew", "safe-chain", "dotnet", "dotnetup", "tmux", "osascript", "defaults", "scutil", "killall",
                     "ssh-keygen", "ssh-agent", "ssh-add", "pbcopy", "code", "nvim", "fzf", "curl",
                     "node", "java", "docker", "gh"]:
            tool = self.bin / name
            tool.write_text(mock)
            tool.chmod(0o755)
        # A minimal environment prevents tools, credentials, and shell settings leaking in.
        self.env = {"HOME": str(self.home), "PATH": str(self.bin) + ":/usr/bin:/bin",
                    "TEST_STATE": str(self.state), "USER": "test-user", "LC_ALL": "C"}
        self.brew_prefix = self.base / "homebrew with spaces"
        self.java_home = self.brew_prefix / "opt/openjdk/libexec/openjdk.jdk/Contents/Home"
        (self.java_home / "bin").mkdir(parents=True)
        shutil.copy2(self.bin / "java", self.java_home / "bin/java")
        nvm = self.brew_prefix / "opt/nvm/nvm.sh"
        nvm.parent.mkdir(parents=True)
        nvm.write_text('nvm() { [[ $1 == --version ]]; }\n')
        self.env["TEST_BREW_PREFIX"] = str(self.brew_prefix)
        self.write_env()

    def write_env(self, extra=""):
        (self.repo / ".env").write_text(
            'GIT_USER_NAME="Test User With Spaces"\nGIT_USER_EMAIL="test@example.invalid"\n'
            'MACHINE_NAME="test-mac"\nCODE_DIRECTORY="$HOME/Code With Spaces"\nDOCK_SIZE=36\n' + extra)

    def run_script(self, name, input="", *args):
        return subprocess.run(["/bin/bash", str(self.repo / name), *args], input=input,
                              text=True, capture_output=True, cwd=self.base, env=self.env, timeout=30)

    def calls(self, command=None):
        path = self.state / "calls.jsonl"
        calls = [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []
        return [call for call in calls if command is None or call[0] == command]

    def assert_success(self, result):
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_main_stops_at_first_failure(self):
        for name in ["install-apps-macos.sh", "settings-macos.sh", "shell-setup.sh", "git-setup.sh",
                     "hammerspoon/hammerspoon.sh"]:
            (self.repo / name).write_text('exit 42\n')
        result = self.run_script("main.sh")
        self.assertEqual(result.returncode, 42)
        self.assertIn("application installation", result.stderr)
        self.assertNotIn("setup complete", result.stdout)

    def test_main_preflights_before_admin_or_installation(self):
        self.write_env('GIT_USER_EMAIL=""\n')
        result = self.run_script("main.sh")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.calls("sudo"), [])
        self.assertEqual(self.calls("brew"), [])

    def test_main_succeeds_from_another_directory(self):
        self.assert_success(self.run_script("main.sh", "n\nn\n"))
        self.assertIn(["brew", "bundle", "--file=" + str(self.repo / "Brewfile")], self.calls("brew"))

    def test_non_macos_is_rejected_before_changes(self):
        self.env["TEST_OS"] = "Linux"
        result = self.run_script("main.sh")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.calls("sudo"), [])

    @unittest.skipUnless(shutil.which("zsh"), "zsh is unavailable")
    def test_fresh_shell_initializes_nvm_and_java(self):
        self.assert_success(self.run_script("shell-setup.sh"))
        command = ('source "$HOME/.zshrc"; nvm --version && '
                   '[[ $NVM_DIR == "$HOME/.nvm" && $JAVA_HOME == "$TEST_JAVA_HOME" && '
                   '$(command -v java) == "$JAVA_HOME/bin/java" ]]')
        self.env["TEST_JAVA_HOME"] = str(self.java_home)
        self.assert_success(subprocess.run([shutil.which("zsh"), "-dfc", command], env=self.env,
                                          text=True, capture_output=True))
        self.assertTrue((self.home / ".nvm").is_dir())
        self.env["JAVA_HOME"] = str(self.home / "personal-jdk")
        command = 'source "$HOME/.zshrc"; [[ $JAVA_HOME == "$HOME/personal-jdk" ]]'
        self.assert_success(subprocess.run([shutil.which("zsh"), "-dfc", command], env=self.env,
                                          text=True, capture_output=True))

    @unittest.skipUnless(shutil.which("zsh"), "zsh is unavailable")
    def test_code_directory_survives_new_shells_and_reruns_without_loading_env(self):
        directory = self.home / "Code 'quoted' $(touch unexpected)"
        directory.mkdir()
        # Quote as Bash input; generated shell settings must remain data too.
        self.write_env("CODE_DIRECTORY=" + "'" + str(directory).replace("'", "'\\''") + "'\n")
        for _ in range(2):
            self.assert_success(self.run_script("shell-setup.sh"))
        (self.repo / ".env").write_text('echo "Private configuration must not be sourced"; exit 42\n')
        self.env["TEST_CODE_DIRECTORY"] = str(directory)
        command = 'source "$HOME/.zshrc"; eval cf; [[ $PWD == "$TEST_CODE_DIRECTORY" ]]'
        self.assert_success(subprocess.run([shutil.which("zsh"), "-dfc", command], env=self.env,
                                          cwd=self.base, text=True, capture_output=True))
        self.assertFalse((self.base / "unexpected").exists())
        self.assertEqual(list((self.home / ".config/dotfiles").glob("settings.zsh.backup.*")), [])

    def test_java_registration_is_created_once_and_preserves_existing_targets(self):
        target = self.home / "JavaVirtualMachines/openjdk.jdk"
        self.env.update(SCRIPT_DIR=str(self.repo), TEST_JDK=str(self.java_home.parents[1]),
                        TEST_JAVA_TARGET=str(target))
        command = 'source "$SCRIPT_DIR/utils.sh"; register_jdk "$TEST_JDK" "$TEST_JAVA_TARGET"'
        for _ in range(2):
            self.assert_success(subprocess.run(["/bin/bash", "-euc", command], env=self.env,
                                              text=True, capture_output=True))
        self.assertEqual(target.resolve(), self.java_home.parents[1].resolve())
        links = [call for call in self.calls("sudo") if call[1:3] == ["ln", "-s"]]
        self.assertEqual(len(links), 1)
        personal = self.home / "personal-jdk"
        personal.mkdir()
        target.unlink()
        target.symlink_to(personal)
        self.assert_success(subprocess.run(["/bin/bash", "-euc", command], env=self.env,
                                          text=True, capture_output=True))
        self.assertEqual(target.resolve(), personal.resolve())

    @unittest.skipUnless(shutil.which("zsh"), "zsh is unavailable")
    def test_doctor_checks_readiness_and_continues_after_failure(self):
        self.assert_success(self.run_script("shell-setup.sh"))
        self.assert_success(self.run_script("dotnet-setup.sh"))
        (self.home / "Code With Spaces").mkdir()
        result = self.run_script("doctor.sh")
        self.assert_success(result)
        self.env["TEST_FAIL"] = "docker:info"
        result = self.run_script("doctor.sh")
        self.assertEqual(result.returncode, 1)
        self.assertIn("NEEDS ATTENTION: Docker engine", result.stdout)
        self.assertIn("OK: GitHub authentication", result.stdout)
        self.assertIn("OK: .NET 11.0 SDK", result.stdout)
        self.assertEqual(self.calls("docker"), [["docker", "info"], ["docker", "compose", "version"]] * 2)
        self.assertEqual(self.calls("gh"), [["gh", "auth", "status"]] * 2)

    def test_safe_chain_setup_runs_after_packages_and_before_dotnet(self):
        self.assert_success(self.run_script("install-apps-macos.sh", "n\n"))
        calls = self.calls()
        bundle = ["brew", "bundle", "--file=" + str(self.repo / "Brewfile")]
        self.assertEqual(self.calls("safe-chain"), [["safe-chain", "setup"]])
        self.assertLess(calls.index(bundle), calls.index(["safe-chain", "setup"]))
        self.assertLess(calls.index(["safe-chain", "setup"]), calls.index(self.calls("dotnetup")[0]))

    def test_failed_package_install_does_not_run_safe_chain_setup(self):
        self.env["TEST_FAIL"] = "brew:bundle"
        result = self.run_script("install-apps-macos.sh", "n\n")
        self.assertEqual(result.returncode, 42)
        self.assertEqual(self.calls("safe-chain"), [])

    def test_failed_safe_chain_setup_stops_installation(self):
        self.env["TEST_FAIL"] = "safe-chain:setup"
        result = self.run_script("install-apps-macos.sh", "n\n")
        self.assertEqual(result.returncode, 42)
        self.assertEqual(self.calls("dotnetup"), [])
        self.assertNotIn("Application installation complete", result.stdout)

    def test_shell_setup_preserves_personal_settings_and_reruns(self):
        personal = "alias personal='printf personal'\n"
        (self.home / ".zshrc").write_text(personal)
        (self.home / ".p10k.zsh").write_text("# personal prompt\n")
        (self.home / ".tmux.conf").write_text("# personal tmux\n")
        self.assert_success(self.run_script("shell-setup.sh"))
        first = (self.home / ".zshrc").read_text()
        clones = self.calls("git")
        self.assert_success(self.run_script("shell-setup.sh"))
        self.assertEqual((self.home / ".zshrc").read_text(), first)
        self.assertTrue(first.startswith(personal))
        self.assertEqual(first.count('source "$HOME/.config/dotfiles/zshrc.zsh"'), 1)
        self.assertEqual((self.home / ".p10k.zsh").read_text(), "# personal prompt\n")
        self.assertTrue((self.home / ".tmux.conf").read_text().startswith("# personal tmux\n"))
        self.assertEqual(len(list(self.home.glob(".zshrc.backup.*"))), 1)
        self.assertEqual(self.calls("git"), clones)
        managed = self.home / ".config/dotfiles/zshrc.zsh"
        self.assertEqual(managed.read_bytes(), (self.repo / ".zsh").read_bytes())

    def test_shell_setup_stops_on_clone_failure(self):
        self.env["TEST_FAIL"] = "git:clone"
        result = self.run_script("shell-setup.sh")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.home / ".zshrc").exists())

    def test_ghostty_configuration_is_copied_without_terminal_automation(self):
        self.assert_success(self.run_script("shell-setup.sh"))
        config = self.home / "Library/Application Support/com.mitchellh.ghostty/config.ghostty"
        self.assertEqual(config.read_bytes(), (self.repo / "ghostty/config.ghostty").read_bytes())
        self.assertEqual(self.calls("osascript"), [])

    def test_ghostty_configuration_is_backed_up_once_before_replacing(self):
        config = self.home / "Library/Application Support/com.mitchellh.ghostty/config.ghostty"
        config.parent.mkdir(parents=True)
        original = b"# personal Ghostty settings\nfont-size = 16\n"
        config.write_bytes(original)
        for _ in range(2):
            self.assert_success(self.run_script("shell-setup.sh"))
        backups = list(config.parent.glob("config.ghostty.backup.*"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_bytes(), original)
        self.assertEqual(config.read_bytes(), (self.repo / "ghostty/config.ghostty").read_bytes())

    @unittest.skipUnless(shutil.which("zsh"), "zsh is unavailable")
    def test_fresh_shell_loads_framework_and_same_plugins_after_rerun(self):
        self.assert_success(self.run_script("shell-setup.sh"))
        command = [shutil.which("zsh"), "-dfc", 'source "$HOME/.zshrc"']
        first = subprocess.run(command, env=self.env, text=True, capture_output=True)
        self.assert_success(first)
        plugins = (self.state / "loaded-plugins").read_text()
        self.assertIn("zsh-autosuggestions", plugins)
        self.assertTrue(plugins.strip().endswith("zsh-syntax-highlighting"))
        self.assert_success(self.run_script("shell-setup.sh"))
        self.assert_success(subprocess.run(command, env=self.env, text=True, capture_output=True))
        self.assertEqual((self.state / "loaded-plugins").read_text(), plugins)

    @unittest.skipUnless(shutil.which("zsh"), "zsh is unavailable")
    def test_file_picker_and_code_preserve_arguments_with_spaces(self):
        self.env["TEST_SELECTION"] = "one file.txt\nanother file.txt"
        script = ('alias sc=broken_picker\nalias code="code ."\n'
                  'source "$DOTFILES_CONFIG"\nsc\ncode "explicit file.txt"\ncode')
        self.env["DOTFILES_CONFIG"] = str(self.repo / ".zsh")
        self.assert_success(subprocess.run([shutil.which("zsh"), "-dfc", script], env=self.env,
                                          text=True, capture_output=True))
        self.assertEqual(self.calls("code"), [["code", "--", "one file.txt", "another file.txt"],
                                               ["code", "explicit file.txt"], ["code", "."]])

    @unittest.skipUnless(shutil.which("zsh"), "zsh is unavailable")
    def test_canceling_file_picker_opens_nothing(self):
        self.env["TEST_FZF_STATUS"] = "130"
        self.env["DOTFILES_CONFIG"] = str(self.repo / ".zsh")
        subprocess.run([shutil.which("zsh"), "-dfc", 'source "$DOTFILES_CONFIG"; sc'],
                       env=self.env, text=True, capture_output=True, check=False)
        self.assertEqual(self.calls("code"), [])

    def test_git_identity_handles_spaces_and_leaves_ssh_alone_when_declined(self):
        ssh = self.home / ".ssh"
        ssh.mkdir()
        config = ssh / "config"
        config.write_text("Host personal\n    HostName example.invalid\n")
        self.assert_success(self.run_script("git-setup.sh", "n\n"))
        self.assertIn(["git", "config", "--global", "user.name", "Test User With Spaces"], self.calls("git"))
        self.assertEqual(config.read_text(), "Host personal\n    HostName example.invalid\n")
        self.assertEqual(self.calls("ssh-keygen"), [])

    def test_incomplete_existing_key_is_not_overwritten(self):
        ssh = self.home / ".ssh"
        ssh.mkdir()
        (ssh / "id_ed25519").write_text("existing-private-key")
        result = self.run_script("git-setup.sh", "y\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual((ssh / "id_ed25519").read_text(), "existing-private-key")
        self.assertEqual(self.calls("ssh-keygen"), [])

    def test_ssh_setup_preserves_config_and_reuses_existing_key(self):
        # Bash can mock an absolute executable name, preserving the system Apple
        # ssh-add choice in production without contacting a real agent in tests.
        hook = self.base / "mock-apple-ssh-add.sh"
        hook.write_text('function /usr/bin/ssh-add { ssh-add "$@"; }\n')
        self.env["BASH_ENV"] = str(hook)
        ssh = self.home / ".ssh"
        ssh.mkdir()
        config = ssh / "config"
        original = "Host personal\n    HostName example.invalid\n"
        config.write_text(original)
        self.assert_success(self.run_script("git-setup.sh", "y\n"))
        self.assert_success(self.run_script("git-setup.sh", "y\n"))
        self.assertTrue(config.read_text().startswith(original))
        self.assertEqual(config.read_text().count("Host github.com"), 1)
        self.assertEqual(len(list(ssh.glob("config.backup.*"))), 1)
        self.assertEqual(self.calls("ssh-keygen"), [["ssh-keygen", "-t", "ed25519", "-C",
                          "test@example.invalid", "-f", str(ssh / "id_ed25519")]])
        self.assertEqual(len(self.calls("ssh-add")), 2)

    def test_changed_managed_files_get_unique_backups(self):
        self.assert_success(self.run_script("shell-setup.sh"))
        managed = self.home / ".config/dotfiles/zshrc.zsh"
        original = managed.read_text()
        (self.repo / ".zsh").write_text(original + "# revised repository config\n")
        self.assert_success(self.run_script("shell-setup.sh"))
        backups = list(managed.parent.glob("zshrc.zsh.backup.*"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_text(), original)
        self.assert_success(self.run_script("shell-setup.sh"))
        self.assertEqual(len(list(managed.parent.glob("zshrc.zsh.backup.*"))), 1)

    def test_managed_symlinks_are_not_overwritten(self):
        personal = self.home / "personal.zsh"
        personal.write_text("# personal configuration\n")
        directory = self.home / ".config/dotfiles"
        directory.mkdir(parents=True)
        (directory / "zshrc.zsh").symlink_to(personal)
        result = self.run_script("shell-setup.sh")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(personal.read_text(), "# personal configuration\n")

    @unittest.skipUnless(shutil.which("lua"), "Lua is unavailable")
    def test_hammerspoon_preserves_saved_key_and_skips_unconfigured_ai(self):
        harness = r'''local key = arg[2]
if key == "missing" then key = nil end
local aiLoaded = false
hs = {
    configdir = "/fixture/hammerspoon",
    settings = {get = function() return key end},
    loadSpoon = function(name)
        if name == "AiHelper" then aiLoaded = true end
        return true
    end,
    pathwatcher = {new = function() return {start = function(self) return self end} end},
    alert = {show = function() end}
}
spoon = {
    AiHelper = {init = function() end, bindHotkeys = function() end},
    WindowManager = {bindHotkeys = function() end}
}
dofile(arg[1])
assert(aiLoaded == (key ~= nil and key ~= "" and key ~= "<API_KEY>"))
assert(dotfilesWatcher ~= nil)
'''
        for key in ["missing", "", "<API_KEY>", "saved-fixture-key"]:
            with self.subTest(key_state="configured" if key == "saved-fixture-key" else "unconfigured"):
                result = subprocess.run([shutil.which("lua"), "-", str(self.repo / "hammerspoon/init.lua"), key],
                                        input=harness, text=True, capture_output=True, env=self.env)
                self.assert_success(result)

    def test_spoons_and_personal_init_are_preserved_on_rerun(self):
        target = self.home / ".hammerspoon"
        target.mkdir()
        (target / "init.lua").write_text("-- personal config\n")
        self.assert_success(self.run_script("hammerspoon/hammerspoon.sh"))
        clones = self.calls("git")
        spoon = target / "Spoons/AiHelper.spoon/init.lua"
        spoon.write_text("-- personal spoon\n")
        self.assert_success(self.run_script("hammerspoon/hammerspoon.sh"))
        self.assertEqual(spoon.read_text(), "-- personal spoon\n")
        self.assertEqual(self.calls("git"), clones)
        entrypoint = (target / "init.lua").read_text()
        self.assertTrue(entrypoint.startswith("-- personal config\n"))
        self.assertEqual(entrypoint.count('dofile(hs.configdir .. "/dotfiles.lua")'), 1)
        self.assertFalse((self.repo / "llm-spoon").exists())

    def test_cleanup_only_previews_and_preserves_personal_files(self):
        for name in ["Downloads", "Desktop", ".Trash", "Library/Logs", "Library/Caches"]:
            directory = self.home / name
            directory.mkdir(parents=True)
            (directory / "keep.txt").write_text("keep")
        self.assert_success(self.run_script("clean-up.sh"))
        self.assertEqual([c for c in self.calls("brew") if c[1] == "cleanup"], [["brew", "cleanup", "--dry-run"]])
        self.assertEqual(len(list(self.home.rglob("keep.txt"))), 5)

    def test_cleanup_requires_confirmation(self):
        self.assertNotEqual(self.run_script("clean-up.sh", "no\n", "--apply").returncode, 0)
        self.assertNotIn(["brew", "cleanup"], self.calls("brew"))
        self.assert_success(self.run_script("clean-up.sh", "CLEAN\n", "--apply"))
        self.assertIn(["brew", "cleanup"], self.calls("brew"))

    def test_apps_wait_for_working_command_line_tools(self):
        self.env["TEST_CLT"] = "missing"
        result = self.run_script("install-apps-macos.sh", "n\n\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.calls("brew"), [])
        self.env["TEST_CLT_INSTALL"] = "ready"
        self.assert_success(self.run_script("install-apps-macos.sh", "n\n\n"))

    def test_rosetta_is_checked_independently(self):
        self.env.update(TEST_ARCH="arm64", TEST_ROSETTA="missing")
        self.assert_success(self.run_script("install-apps-macos.sh", "n\n"))
        self.assertIn(["softwareupdate", "--install-rosetta", "--agree-to-license"], self.calls("softwareupdate"))
        self.assert_success(self.run_script("install-apps-macos.sh", "n\n"))
        installs = [c for c in self.calls("softwareupdate") if "--install-rosetta" in c]
        self.assertEqual(len(installs), 1)

    def test_dotnet_setup_tracks_all_four_channels_on_rerun(self):
        for _ in range(2):
            self.assert_success(self.run_script("dotnet-setup.sh"))
        expected = ["dotnetup", "sdk", "install", "8.0", "9.0", "10.0", "11.0",
                    "--install-path", str(self.home / ".dotnetup/dotnet"),
                    "--interactive", "false", "--no-progress", "--require-muxer-update"]
        self.assertEqual(self.calls("dotnetup"), [expected, expected])
        self.assertEqual(self.calls("curl"), [])
        self.assertFalse((self.home / ".zshrc").exists())

    def test_dotnet_setup_bootstraps_manager_once(self):
        (self.bin / "dotnetup").rename(self.base / "hidden-dotnetup")
        for _ in range(2):
            self.assert_success(self.run_script("dotnet-setup.sh"))
        self.assertEqual(self.calls("curl"), [["curl", "-fsSL", "https://aka.ms/dotnetup/get-dotnetup.sh"]])
        self.assertTrue((self.home / ".dotnetup/dotnetup").is_file())

    def test_dotnet_setup_stops_when_bootstrap_download_fails(self):
        (self.bin / "dotnetup").rename(self.base / "hidden-dotnetup")
        self.env["TEST_FAIL"] = "curl"
        result = self.run_script("dotnet-setup.sh")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.home / ".dotnetup/dotnetup").exists())

    def test_dotnet_install_failure_stops_global_tool_installation(self):
        self.env["TEST_FAIL"] = "dotnetup:sdk"
        result = self.run_script("install-apps-macos.sh", "n\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.calls("dotnet"), [])

    def test_dotnet_setup_requires_all_four_sdk_families(self):
        self.env["TEST_SDK_VERSIONS"] = "8.0.416\n9.0.308\n10.0.103"
        result = self.run_script("dotnet-setup.sh")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("missing the .NET 11.0 SDK", result.stderr)

    @unittest.skipUnless(shutil.which("zsh"), "zsh is unavailable")
    def test_shell_prefers_dotnetup_sdk_over_system_sdk(self):
        self.assert_success(self.run_script("dotnet-setup.sh"))
        self.env["DOTFILES_CONFIG"] = str(self.repo / ".zsh")
        command = 'source "$DOTFILES_CONFIG"; [[ $(command -v dotnet) == "$HOME/.dotnetup/dotnet/dotnet" && $DOTNET_ROOT == "$HOME/.dotnetup/dotnet" ]]'
        self.assert_success(subprocess.run([shutil.which("zsh"), "-dfc", command], env=self.env,
                                          text=True, capture_output=True))

    def test_existing_tools_are_skipped_case_insensitively(self):
        self.env["TEST_DOTNET_LIST"] = "\n".join([
            "dotnet-ef 1.0 ef", "dotnet-outdated 1.0 outdated", "dotnet-script 1.0 script",
            "coverlet.console 1.0 coverlet", "microsoft.dotnet-httprepl 1.0 httprepl",
            "csharpier 1.0 csharpier", "dotnet-dump 1.0 dump", "dotnet-serve 1.0 serve",
            "dotnet-counters 1.0 counters", "dotnet-trace 1.0 trace"])
        self.assert_success(self.run_script("install-apps-macos.sh", "n\n"))
        self.assertEqual([c for c in self.calls("dotnet") if c[1:3] == ["tool", "install"]], [])

    def test_homebrew_environment_failure_stops_installation(self):
        self.env["TEST_FAIL"] = "brew:shellenv"
        result = self.run_script("install-apps-macos.sh", "n\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn(["brew", "update"], self.calls("brew"))

    def test_invalid_settings_fail_before_system_changes(self):
        for extra in ['DOCK_SIZE="not-a-number"\n', 'CODE_DIRECTORY="relative/path"\n',
                      'MACHINE_NAME="invalid host name"\n']:
            with self.subTest(setting=extra.split("=")[0]):
                self.write_env(extra)
                result = self.run_script("settings-macos.sh")
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(self.calls("defaults"), [])
                self.assertEqual(self.calls("scutil"), [])

    def test_settings_backup_is_kept_outside_desktop_and_not_replaced(self):
        self.assert_success(self.run_script("settings-macos.sh"))
        backup = self.home / ".local/state/dotfiles/backups/sidebarlists.plist"
        backup.write_text("original backup")
        self.assert_success(self.run_script("settings-macos.sh"))
        self.assertEqual(backup.read_text(), "original backup")
        self.assertFalse((self.home / "Desktop").exists())


if __name__ == "__main__":
    unittest.main()
