#!/usr/bin/env bash
#
# zenix: Xcode palette for tokyo-night-tmux.
#
# Installed over the plugin's own src/themes.sh by install.sh. The plugin ships
# four hardcoded palettes (night, storm, moon, day) and offers no hook for a
# custom one, and all twelve of its widget scripts source this file -- so owning
# it is the only way to recolour the whole bar rather than just the segments
# spelled out in tokyo-night.tmux.
#
# Every key the plugin reads anywhere is defined here, so nothing falls back to
# an empty colour. Slots are mapped by how the plugin *uses* them, not by ANSI
# name: `bblack` is a panel background in its format strings, so it takes a dark
# value rather than the bright grey ANSI would imply.

TRANSPARENT_THEME="$(tmux show-option -gv @tokyo-night-tmux_transparent)"

# >>> zenix theme <<<
declare -A THEME=(
  ["background"]="#131315"
  ["foreground"]="#d6d3cc"

  ["black"]="#2b2b30"
  ["red"]="#d2acaa"
  ["green"]="#a9c2bb"
  ["yellow"]="#d4c6a5"
  ["blue"]="#93aab3"
  ["magenta"]="#a7bfc9"
  ["cyan"]="#a7bfc9"
  ["white"]="#d6d3cc"

  ["bblack"]="#1f1f23"
  ["bred"]="#d3b89f"
  ["bgreen"]="#bdd0c6"
  ["byellow"]="#d4c6a5"
  ["bblue"]="#a7bfc9"
  ["bmagenta"]="#bfb4cf"
  ["bcyan"]="#bdd0c6"
  ["bwhite"]="#a3a09a"

  ["ghgreen"]="#a9c2bb"
  ["ghmagenta"]="#a99cbd"
  ["ghred"]="#d2acaa"
  ["ghyellow"]="#d3b89f"
)
# >>> end zenix theme <<<

if [ "${TRANSPARENT_THEME}" == 1 ]; then
  THEME["background"]="default"
fi

RESET="#[fg=${THEME[foreground]},bg=${THEME[background]},nobold,noitalics,nounderscore,nodim]"
