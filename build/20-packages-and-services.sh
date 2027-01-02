#!/usr/bin/env bash

set -euo pipefail

###############################################################################
# Default packages and services
###############################################################################
# This phase owns RPM and COPR installation. Packages are installed here, never
# in 10-overlay.sh, so a filesystem-overlay change cannot invalidate the
# expensive package layer above it.
#
# The default set keeps the reference image functional on first boot:
#   just  - the ujust entry point; base Fedora ships no just binary
#   gum   - interactive prompts used by the shared and custom ujust recipes
#   fzf   - ujust --choose, without a first-use Homebrew download
#   jq    - the ublue setup hooks and several recipes
#   podman-compose - compose support for the base Podman installation
#   podman-docker   - provides the docker command as a Podman wrapper
#   openfortivpn, ppp - VPN client and PPP support
#   openssh-askpass - desktop prompts for agent-backed security-key touches
#   adw-gtk3-theme, qt6ct - GTK 3 theme and Qt 6 appearance configuration
#   kf6-kimageformats - additional Qt 6 image format plugins
#   uupd  - background update policy, from the ublue-os/packages COPR
###############################################################################

# Source helper functions
# shellcheck source=/dev/null
source /ctx/build/copr-helpers.sh

# Enable nullglob for all glob operations to prevent failures on empty matches
shopt -s nullglob

echo "::group:: Install Default Packages"

if rpm -q firefox >/dev/null 2>&1; then
	echo "::group:: Remove base-provided browser"
	dnf5 remove -y firefox
	echo "::endgroup::"
fi

dnf5 install -y just gum fzf jq podman-compose podman-docker openfortivpn ppp openssh-askpass adw-gtk3-theme qt6ct kf6-kimageformats

echo "::endgroup::"

echo "::group:: Install Homebrew build requirements"

# Homebrew on Linux requires the host toolchain; its own gcc formula cannot
# replace the system compiler used by Homebrew's bootstrap and post-install steps.
dnf5 group install -y development-tools
dnf5 install -y procps-ng curl file

echo "::endgroup::"

echo "::group:: Install uupd"

# uupd owns the update policy. Its binary comes from the ublue-os/packages
# COPR; Common's shared layer (already overlaid) supplies /etc/uupd/config.json,
# the AC-connect udev rule and service, the post-suspend timer, and the
# ConditionACPower drop-in — so a desktop updates on schedule and a laptop
# updates once it is on AC.
copr_install_isolated "ublue-os/packages" uupd

echo "::endgroup::"

echo "::group:: Enable update services"

# Enable explicitly rather than relying on the shipped preset, matching how
# 10-overlay.sh enables the Brew and Flatpak units.
systemctl enable uupd.timer
systemctl enable uupd-resume.timer

echo "::endgroup::"

# Restore default glob behavior
shopt -u nullglob
