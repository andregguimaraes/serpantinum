# Experimental Kali Linux support

This work targets Kali Rolling on x86-64 with a separate Sway session. It is
not a statement of support for Debian stable, other Debian derivatives, ARM,
or the existing Xfce/X11 session. The installer preserves the existing display
manager by default: leave SDDM disabled to keep LightDM and Xfce available.

Install from a local checkout of this branch, run `bash install/install.sh` as
a regular user, and select **Sway** in the compositor selection screen. Log
out and choose **Sway** at the login screen. The installer backs up an existing
Sway configuration before deploying its own. Its Sway configuration uses a US
keyboard layout by default; change `~/.config/sway/configDir/input` if needed.

Kali's package archive supplies Quickshell, Sway and most dependencies. The
installer downloads fixed releases of Matugen, Satty and adw-gtk3 and checks
SHA-256 before unpacking. The Kali path uses wf-recorder by default when
GPU Screen Recorder is unavailable. Other compositor choices may not be
available from Kali's repositories. The current daemon releases and Matugen
restrict this experimental installation to x86-64.

For a fresh Kali installation, automatic updates are disabled: upstream release
manifests do not include this fork's changes and can replace them. Do not use
the upstream automatic or manual updater until a compatible release and update
source exist. Existing user preferences are preserved.

Container testing does not exercise a real graphics driver, login manager,
audio, lock screen, hardware, or a complete desktop. Test these in a disposable
Kali VM before relying on the installation.
