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

New Sway installs open regular application windows floating, with a title bar
and borders. Drag the title bar to move a window or drag its border to resize
it; Super+Q closes the focused window. Super+Shift+F switches a window between
floating and tiled. Sway's title bars do not provide the XFCE window buttons.
The bundled Kitty configuration also enables its window decorations, including
when Kitty is used with other compositors.

On Kali running in VirtualBox, selecting Sway adds a managed block to the
user's `~/.xsessionrc`. For Sway sessions started through LightDM, this uses
the pixman compositor and Qt software rendering to avoid the VirtualBox EGL
failure observed on the Kali 2026.3 x86-64 image. Rendering may be slower and
the workaround does not apply to Sway started outside that login flow. Existing
file contents are preserved, and uninstall removes the managed block.

SDDM is optional. On Kali the installer installs it without an unattended
package dialog, retains LightDM, and selects SDDM for the next boot. On
VirtualBox its Sway session loads the same software-rendering workaround.
To return to LightDM, run `sudo dpkg-reconfigure lightdm`, select `lightdm`,
and reboot. SDDM's X11 greeter and the Sway login were tested on the 2026.3
VirtualBox x86-64 image; other environments may behave differently.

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

Telemetry is off by default for new installs and can be enabled in the
installer. Existing explicit telemetry preferences are preserved. The
installer refuses to install Ski when its release checksum is unavailable or
does not match.

When using Serpantinum's suspend command, suspend is cancelled if the
compositor does not confirm a secure lock and visible lock surfaces. This
check does not cover suspend requested by external desktop or system tools.

Container testing does not exercise a real graphics driver, login manager,
audio, lock screen, hardware, or a complete desktop. Test these in a disposable
Kali VM before relying on the installation.
