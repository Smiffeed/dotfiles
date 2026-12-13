# Dotfiles

A Wayland desktop (niri) set up across several machines and meant to be forked. These terms name the concepts the configs share.

## Language

**Role**:
A job the desktop needs an app for (terminal, files, edit, browse), named apart from whichever app currently fills it.
_Avoid_: app, program (when you mean the job rather than the binary)

**Role launcher**:
The one entry point every launch site calls to fill a Role.
_Avoid_: wrapper, helper script

**Launch site**:
Any place in the configs that starts an app: a keybind, a bar click, a file-manager opener, a script.
_Avoid_: caller, hook

**Repo default**:
The app the repo picks for a Role when the machine says nothing.
_Avoid_: fallback, global setting

**Machine override**:
A per-machine choice of app for a Role, kept outside the repo so git never sees it.
_Avoid_: host config, local config
