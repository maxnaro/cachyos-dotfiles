# Windows desktop and WSL terminal on CachyOS

The opt-in desktop profile uses Hyprland for the GlazeWM keymap, Quickshell for
the Zebar-style overlay and Vicinae for search and window switching. A workspace
switch reveals battery, workspaces, and clock on the affected output. Holding
either Alt reveals all outputs. The panels hide 1.2 seconds after the switch
or the last Alt release. The panels are click-through and reserve no space.

## Install and preview

Run the package installation from a terminal that can prompt for sudo.

```bash
cd ~/dotfiles
mapfile -t desktop_packages < packages/desktop-parity.txt
sudo pacman -Syu --needed "${desktop_packages[@]}" atuin
yay -S --needed vicinae-bin
./setup.sh --only desktop-parity,fish,tmux --with-tmux-plugins
python3 scripts/activate_desktop.py
qs -c dotfiles-overlay
```

In another terminal, use the existing workspace shortcuts to preview the
overlay. You can also trigger it directly with
`hyprctl eval 'hl.dispatch(hl.dsp.event("dotfiles-overlay:hold"))'` and
`hyprctl eval 'hl.dispatch(hl.dsp.event("dotfiles-overlay:release"))'`.
Stop the foreground preview with Ctrl+C before activating.

The installer backs up Fish, tmux, Kitty, and other replaced files and prints
each backup path. It leaves Fish universal variables and history in place.
New terminal sessions use the linked configuration. A running tmux server
continues using the loaded configuration until explicitly reloaded or restarted.

## Activate and roll back

```bash
python3 scripts/activate_desktop.py --apply
```

The activation script verifies the combined Hyprland configuration and prints
a backup path. Sign out and back in to start the replacement services. Use
Alt+Space for apps and file names, or Super+Tab for a dedicated list of open
windows. Vicinae builds its filename index in the background on first use.

To restore Noctalia, copy the printed `hyprland.lua.before-parity.*` backup to
`~/.config/hypr/hyprland.lua`, then sign out and back in. For terminal rollback,
restore the exact config backups printed by setup. The Windows and WSL repos
serve as the behavioral reference.

## Verify the session

Check Alt hold and release, switching workspaces on one and two outputs,
AltGr typing, and clicking a window through the visible overlay. Check file
search and focusing an existing window on another workspace. Test screenshots,
hardware keys, notifications, and locking after logging in. Run
`lua tests/test_parity.lua` for mocked Alt and display assignment checks.
