{inputs, ...}: {
  imports = [inputs.tmux-rex-bridge.homeModules.default];
  services.tmux-rex-bridge = {
    enable = true;
    tailscale.enable = true;
  };
}
