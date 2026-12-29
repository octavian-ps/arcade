#!/bin/sh
# The git part of the Add-ons panel. All input comes in through variables, never as code.
# install: ADDON_URL, ADDON_NAME    update, remove: ADDON_NAME    copy: ADDON_FROM, ADDON_NAME
export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=true
home=$ENGINE_PROJECT/addons
case $ADDON_NAME in ''|.*|-*|*/*) echo "FAILED That is not a usable name."; exit 1 ;; esac
mkdir -p "$home" || { echo "FAILED Cannot write to $home"; exit 1; }
case $1 in
  install)
    [ -e "$home/$ADDON_NAME" ] && { echo "FAILED $ADDON_NAME is already installed."; exit 1; }
    new=$home/.new-$$; trap 'rm -rf "$new"' EXIT
    if ! timeout 120 git clone --quiet --depth 1 -- "$ADDON_URL" "$new" 2> "$new.txt"; then
      why=$(grep -v '^$' "$new.txt" | tail -1); rm -f "$new.txt"
      echo "FAILED Could not download it: ${why:-no answer after two minutes}"; exit 1
    fi
    rm -f "$new.txt"
    [ -f "$new/addon.txt" ] || { echo "FAILED This repository is not an Arcade add-on, it has no addon.txt."; exit 1; }
    mv -- "$new" "$home/$ADDON_NAME" && echo "DONE Installed $ADDON_NAME." ;;
  copy)
    [ -e "$home/$ADDON_NAME" ] && { echo "FAILED $ADDON_NAME is already installed."; exit 1; }
    cp -r -- "$ADDON_FROM" "$home/$ADDON_NAME" && echo "DONE Installed $ADDON_NAME." ;;
  update)
    [ -d "$home/$ADDON_NAME/.git" ] || { echo "FAILED $ADDON_NAME did not come from GitHub, so it cannot be updated."; exit 1; }
    before=$(git -C "$home/$ADDON_NAME" rev-parse HEAD)
    if ! why=$(timeout 120 git -C "$home/$ADDON_NAME" pull --quiet --ff-only 2>&1); then
      echo "FAILED Could not update: $(echo "$why" | grep -v '^$' | tail -1)"; exit 1
    fi
    if [ "$before" = "$(git -C "$home/$ADDON_NAME" rev-parse HEAD)" ]; then echo "DONE $ADDON_NAME is up to date."; else echo "DONE Updated $ADDON_NAME."; fi ;;
  remove)
    gio trash -- "$home/$ADDON_NAME" && echo "DONE Moved $ADDON_NAME to the trash." || echo "FAILED Could not move $ADDON_NAME to the trash." ;;
esac
