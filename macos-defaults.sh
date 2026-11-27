#!/usr/bin/env bash
# macos-defaults.sh
# Run this once on a fresh macOS setup to apply system-level preferences.
# Usage: bash macos-defaults.sh

set -euo pipefail

echo "Applying macOS defaults..."

# ── Font Rendering ────────────────────────────────────────────────────────────
# Disable LCD subpixel font smoothing (prevents fonts appearing thick/heavy).
# Without this, terminal fonts (e.g. Alacritty) look noticeably bolder.
defaults write -g CGFontRenderingFontSmoothingDisabled -bool YES

# Set font smoothing level to 0 (off) for the crispest rendering.
# Values: 0=off, 1=light, 2=medium, 3=heavy
defaults -currentHost write -g AppleFontSmoothing -int 0

echo "Done. Fully quit and reopen any open apps (especially terminals) for changes to take effect."
echo "A full logout/login may be required for some apps."
