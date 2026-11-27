#!/usr/bin/env python3
"""Validate or activate the parity profile using one reversible Hyprland edit."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

MODULE = 'require("dotfiles-parity")'
REQUIRED = ("qs", "vicinae", "hyprlock", "hyprpaper", "swaync", "swaync-client",
            "playerctl", "brightnessctl", "wpctl", "grim", "slurp", "satty",
            "pavucontrol", "wlogout")


def config_for_parity(original):
    if MODULE in original.splitlines():
        return original
    for module in ("autostart", "workspaces"):
        line = f'require("config.{module}")\n'
        if original.count(line) != 1:
            raise ValueError(f"Expected one {line.strip()} in the CachyOS configuration")
        original = original.replace(line, "")
    original = re.sub(
        r'^dofile\(.*dotfiles-dock\.lua.*\)\s*$', "", original, flags=re.MULTILINE
    )
    return original.rstrip() + "\n" + MODULE + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="Back up and activate for next login")
    args = parser.parse_args()
    config_dir = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "hypr"
    config = config_dir / "hyprland.lua"
    original = config.read_text()
    updated = config_for_parity(original)
    if args.apply:
        missing = [command for command in REQUIRED if not shutil.which(command)]
        if missing:
            raise ValueError("Install required desktop commands first: " + ", ".join(missing))
        if config.is_symlink():
            raise ValueError(f"Activation expects a regular CachyOS configuration: {config}")
    with tempfile.TemporaryDirectory(prefix="dotfiles-hypr-") as directory:
        candidate = Path(directory) / "hyprland.lua"
        for sibling in ("config", "dotfiles-parity.lua"):
            (candidate.parent / sibling).symlink_to(config_dir / sibling)
        candidate.write_text(updated)
        subprocess.run(["Hyprland", "--verify-config", "-c", str(candidate)], check=True)

    if args.apply and updated != original:
        with tempfile.TemporaryDirectory(prefix=".dotfiles-stage-", dir=config_dir) as directory:
            candidate = Path(directory) / "hyprland.lua"
            candidate.write_text(updated)
            shutil.copymode(config, candidate)
            with tempfile.NamedTemporaryFile(prefix="hyprland.lua.before-parity.", dir=config_dir,
                                             delete=False) as backup:
                backup.write(original.encode())
            os.replace(candidate, config)
        print(f"Backup: {backup.name}")
        print("Sign out and back in to start the replacement desktop services.")
    elif args.apply:
        print("The desktop profile is already active in Hyprland's configuration.")
    else:
        print("Staged Hyprland configuration validated.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error))
