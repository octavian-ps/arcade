#!/bin/sh
# Puts Arcade into the app menu of the desktop, for this user only.
to=${XDG_DATA_HOME:-$HOME/.local/share}/applications
mkdir -p "$to" || exit 1
cat > "$to/arcade.desktop" <<END
[Desktop Entry]
Type=Application
Name=Arcade
Comment=Make 3D games in Arc
Exec="$ENGINE_ROOT/editor.sh"
Icon=$ENGINE_ROOT/core/logo.svg
Categories=Development;
StartupWMClass=arcade
END
