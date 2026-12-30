#!/usr/bin/env bash
HYPRGAMEMODE=$(hyprctl getoption animations:enabled | awk 'NR==1{print $2}')
if [ "$HYPRGAMEMODE" = 1 ] ; then
    hyprctl eval 'hl.config({
      animations = { enabled = false },
      decoration = {
        blur = { enabled = false },
        rounding = 0,
        shadow = { enabled = false },
      },
      general = {
        border_size = 1,
        gaps_in = 0,
        gaps_out = 0,
      },
    })'
    hyprctl eval 'hl.monitor({ output = "DP-1", mode = "2560x1440@120", position = "3440x-560", scale = 1, transform = 1 })'
    hyprctl eval 'hl.monitor({ output = "DP-3", mode = "3440x1440@175", position = "0x0", scale = 1 })'
    exit
fi
hyprctl reload
