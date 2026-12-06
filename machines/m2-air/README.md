# m2-air

Apple Silicon MacBook Air, managed by nix-darwin for `brandonwang`.
The host shares the repository's Zsh, Git, Neovim, tmux and theme settings,
uses the same AeroSpace bindings as `oai-dev`, and adds Kitty and Codex CLI.
It deliberately omits the work machine's OpenAI checkout and Python paths.
ChatGPT is the native Homebrew cask; existing unrelated Homebrew apps are retained.

The checkout lives at `/Users/brandonwang/stuff/nix-config`.
Install multi-user Nix using the official macOS installer before the first build:

```sh
sh ~/Downloads/install-nix.sh --daemon
```

Then open a fresh Terminal and build and activate the pinned configuration:

```sh
cd ~/stuff/nix-config
nix --extra-experimental-features 'nix-command flakes' build .#darwinConfigurations.m2-air.system
sudo ./result/sw/bin/darwin-rebuild switch --flake .#m2-air
```

Subsequent updates use `nix-rs`. Home Manager backs up conflicting user files
with the `.before-m2-air` suffix. Keep those backups until the new shell setup
has been checked. Grant AeroSpace Accessibility access in System Settings when
prompted. ChatGPT and Codex require their own interactive sign-in.

Initial preparation (2026-11-28): configuration evaluated successfully on
Blackmoon and the Git checkout was copied to the Mac. The full native build
passed after installing Nix. Codex CLI 0.170.0 and headless Neovim both ran
successfully from the built environment. ChatGPT 26.1120.50957 was adopted by
Homebrew. System generation 1 is active and the hostname is `m2-air`.
Login-shell paths, Codex, and Neovim were verified after activation.

The old `~/.config/nvim` directory symlink is preserved as
`~/.config/nvim.before-m2-air`; the new directory contains only managed links,
avoiding the old checkout's conflicting `init.vim`. The default empty
`~/Obsidian Vault` directory was created for the shared Neovim plugin.
The initial incomplete zplug cache is preserved as `~/.zplug/cache.before-m2-air`;
plugins were installed and the cache regenerated successfully.

AeroSpace's launch agent is running, but its command socket was not available
at verification time. Complete any Accessibility prompt on the Mac before
checking window-management behavior.
