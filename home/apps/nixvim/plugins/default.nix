{
  config,
  pkgs,
  lib,
  ...
}: let
  p = (import ../../../theme/palettes.nix {inherit lib;}).app;
  hl = fg: bg: {inherit fg bg;};
in {
  imports = [
    ./airline.nix
    ./lsp.nix
    ./fzf.nix
    ./commentary.nix
    ./flash.nix
    ./hop.nix
    ./obsidian.nix
    ./avante.nix
  ];
  programs.nixvim = {
    colorschemes.ayu = {
      enable = true;
      settings.overrides =
        if config.variables.desktopStyle.apps.enable
        then {
          Normal = hl p.text p.background;
          NormalFloat = hl p.text p.surface;
          SignColumn = hl p.muted p.background;
          FoldColumn = hl p.muted p.background;
          Folded = hl p.muted p.surface;
          CursorLine = {bg = p.surface;};
          CursorColumn = {bg = p.surface;};
          ColorColumn = {bg = p.surface;};
          Visual = hl p.text p.selection;
          Pmenu = hl p.text p.surface;
          PmenuSel = hl p.text p.selection;
          FloatBorder = hl p.teal p.surface;
          WinSeparator = hl p.raised p.background;
          StatusLine = hl p.text p.selection;
          StatusLineNC = hl p.muted p.surface;
          Comment = {
            fg = p.muted;
            italic = true;
          };
          Function = {fg = p.teal;};
          Keyword = {fg = p.lavender;};
        }
        else {
          Normal = {bg = "None";};
          NormalFloat = {bg = "None";};
          ColorColumn = {bg = "None";};
          SignColumn = {bg = "None";};
          Folded = {bg = "None";};
          FoldColumn = {bg = "None";};
          CursorLine = {bg = "None";};
          CursorColumn = {bg = "None";};
          VertSplit = {bg = "None";};
        };
    };
    nixpkgs.useGlobalPackages = true;
    extraPackages = [
      pkgs.nodejs
    ];
    globals.copilot_node_command = lib.mkForce "${pkgs.nodejs}/bin/node";

    plugins = {
      indent-blankline.enable = true;
      treesitter.enable = true;
      rainbow-delimiters = {
        enable = true;
      };
      # todo camelcase motion

      copilot-vim.enable = true;
    };
  };
}
