#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# force-macos-update.sh
# Upload this to Intune: Devices > macOS > Shell scripts
# Run script as signed-in user: NO  (must run as root)
# ─────────────────────────────────────────────────────────────────────────────

# ── 1. Check for available updates ───────────────────────────────────────────
UPDATES=$(softwareupdate --list 2>&1)

# If nothing to install, exit cleanly
if echo "$UPDATES" | grep -q "No new software available"; then
    echo "macOS is already up to date. Nothing to do."
    exit 0
fi

echo "Updates found:"
echo "$UPDATES"

# ── 2. Warn the logged-in user with a dialog (give them 5 minutes notice) ────
CURRENT_USER=$(stat -f "%Su" /dev/console)

if [ -n "$CURRENT_USER" ] && [ "$CURRENT_USER" != "root" ]; then
    USER_ID=$(id -u "$CURRENT_USER")

    # Show a dialog — user clicks OK to acknowledge (they can't cancel the update)
    launchctl asuser "$USER_ID" osascript <<'APPLESCRIPT'
tell application "System Events"
    display dialog "⚠️  A required macOS update will begin installing in 5 minutes.

Your Mac will restart automatically when done. Please save all open work now.

This update is required by your IT department and cannot be postponed." ¬
        buttons {"OK — I'll Save My Work"} ¬
        default button 1 ¬
        with title "Required System Update" ¬
        with icon caution ¬
        giving up after 300
end tell
APPLESCRIPT
fi

# ── 3. Wait 5 minutes to give the user time to save work ─────────────────────
echo "Waiting 5 minutes before installing..."
sleep 300

# ── 4. Install all available updates and restart ──────────────────────────────
echo "Starting macOS update installation..."
softwareupdate --install --all --restart --force

# Note: if --restart is blocked (e.g. FileVault is active and no one is logged in),
# the Mac will install updates and queue a restart for next login.
