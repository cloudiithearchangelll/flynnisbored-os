#!/usr/bin/env bash
# FlynnIsBored OS 2.0 "Boredom 2.0" - build script
# Builds a bootable live ISO (Debian 13 "trixie" + a cleaned-up XFCE desktop).
# Run on a Debian/Ubuntu machine (or VM) with internet access:
#   sudo ./build.sh
set -euo pipefail

VERSION="2.0"

if [[ $EUID -ne 0 ]]; then
  echo "Please run as root: sudo ./build.sh" >&2
  exit 1
fi

if ! command -v lb >/dev/null 2>&1; then
  echo "Installing live-build and dependencies..."
  apt-get update
  apt-get install -y live-build debootstrap xorriso squashfs-tools
fi

WORKDIR="${PWD}/flynnisbored-build"
mkdir -p "$WORKDIR"
cd "$WORKDIR"

# ---------------------------------------------------------------
# 1. Base configuration
# ---------------------------------------------------------------
lb clean --purge >/dev/null 2>&1 || true

lb config \
  --distribution trixie \
  --architectures amd64 \
  --archive-areas "main contrib non-free-firmware" \
  --binary-images iso-hybrid \
  --iso-application "FlynnIsBored OS" \
  --iso-publisher "Flynn" \
  --iso-volume "FLYNNISBORED" \
  --bootappend-live "boot=live components quiet splash hostname=flynnisbored username=flynn"

# ---------------------------------------------------------------
# 2. Packages
# ---------------------------------------------------------------
mkdir -p config/package-lists
cat > config/package-lists/flynnisbored.list.chroot <<'EOF'
# Desktop (trimmed down: no xfce4-goodies clutter)
xfce4
xfce4-whiskermenu-plugin
xfce4-screenshooter
xfce4-taskmanager
xfce4-notifyd
xfce4-pulseaudio-plugin
ristretto
mousepad
lightdm
lightdm-gtk-greeter
network-manager-gnome
pipewire-audio
firefox-esr
# Look and feel
arc-theme
papirus-icon-theme
fonts-comic-neue
fonts-jetbrains-mono
fonts-noto-color-emoji
# Virtual machine integration (resize screen, shared clipboard)
open-vm-tools-desktop
spice-vdagent
# Installer
calamares
calamares-settings-debian
# Everyday tools
sudo
unattended-upgrades
curl
wget
git
vim
nano
htop
fastfetch
cowsay
fortune-mod
file-roller
# PDF tools
okular
pdfarranger
# Office suite
libreoffice-writer
libreoffice-calc
libreoffice-impress
libreoffice-draw
libreoffice-math
libreoffice-gtk3
hunspell-en-au
# Hardware support
firmware-linux
firmware-misc-nonfree
EOF

# ---------------------------------------------------------------
# 3. Files baked into the image
# ---------------------------------------------------------------
XF=config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml
mkdir -p config/includes.chroot/usr/local/bin
mkdir -p config/includes.chroot/usr/share/backgrounds
mkdir -p config/includes.chroot/etc/lightdm
mkdir -p "$XF"

# The signature command
cat > config/includes.chroot/usr/local/bin/imbored <<'EOF'
#!/usr/bin/env bash
# Suggests something to do when you're bored.
ideas=(
  "Learn to solve a Rubik's cube"
  "Write a tiny game in Python"
  "Rice your desktop for the 10th time"
  "Break something, then fix it"
  "Read the man page for a command you've never used"
  "Set up a home server"
  "Learn a keyboard shortcut you don't know"
  "Go outside (briefly)"
  "Build your own kernel"
  "Make a playlist for coding"
  "Fork your own distro"
  "Teach someone else Linux"
)
choice="${ideas[RANDOM % ${#ideas[@]}]}"
if command -v cowsay >/dev/null 2>&1; then
  cowsay "Bored? $choice."
else
  echo "Bored? $choice."
fi
EOF
chmod +x config/includes.chroot/usr/local/bin/imbored

# Wallpaper (cleaner, minimal)
cat > config/includes.chroot/usr/share/backgrounds/flynnisbored.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#14161f"/>
      <stop offset="1" stop-color="#1d2540"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.78" cy="0.25" r="0.55">
      <stop offset="0" stop-color="#5b8cff" stop-opacity="0.28"/>
      <stop offset="1" stop-color="#5b8cff" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect width="1920" height="1080" fill="url(#bg)"/>
  <rect width="1920" height="1080" fill="url(#glow)"/>
  <circle cx="120" cy="960" r="34" fill="#5b8cff"/>
  <text x="120" y="973" text-anchor="middle" font-family="Comic Neue, DejaVu Sans, sans-serif"
        font-size="38" font-weight="700" fill="#14161f">F</text>
  <text x="180" y="958" font-family="Comic Neue, DejaVu Sans, sans-serif"
        font-size="34" font-weight="600" fill="#ffffff" fill-opacity="0.92">FlynnIsBored OS</text>
  <text x="180" y="992" font-family="Comic Neue, DejaVu Sans, sans-serif"
        font-size="20" fill="#ffffff" fill-opacity="0.5">Boredom 2.0</text>
</svg>
EOF

# Wallpaper for new users
cat > "$XF/xfce4-desktop.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-desktop" version="1.0">
  <property name="backdrop" type="empty">
    <property name="screen0" type="empty">
      <property name="monitorscreen" type="empty">
        <property name="workspace0" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/flynnisbored.svg"/>
          <property name="image-style" type="int" value="5"/>
        </property>
      </property>
      <property name="monitor0" type="empty">
        <property name="workspace0" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/flynnisbored.svg"/>
          <property name="image-style" type="int" value="5"/>
        </property>
      </property>
    </property>
  </property>
</channel>
EOF

# GTK theme, icons, fonts
cat > "$XF/xsettings.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
  <property name="Net" type="empty">
    <property name="ThemeName" type="string" value="Arc-Dark"/>
    <property name="IconThemeName" type="string" value="Papirus-Dark"/>
  </property>
  <property name="Gtk" type="empty">
    <property name="FontName" type="string" value="Comic Neue 10"/>
    <property name="MonospaceFontName" type="string" value="JetBrains Mono 10"/>
  </property>
  <property name="Xft" type="empty">
    <property name="Antialias" type="int" value="1"/>
    <property name="Hinting" type="int" value="1"/>
    <property name="HintStyle" type="string" value="hintslight"/>
    <property name="RGBA" type="string" value="rgb"/>
  </property>
</channel>
EOF

# Window manager: matching theme, centred titles, soft shadows
cat > "$XF/xfwm4.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="Arc-Dark"/>
    <property name="title_font" type="string" value="Comic Neue Bold 10"/>
    <property name="title_alignment" type="string" value="center"/>
    <property name="use_compositing" type="bool" value="true"/>
    <property name="show_dock_shadow" type="bool" value="true"/>
    <property name="show_frame_shadow" type="bool" value="true"/>
    <property name="show_popup_shadow" type="bool" value="true"/>
  </property>
</channel>
EOF

# Login screen
cat > config/includes.chroot/etc/lightdm/lightdm-gtk-greeter.conf <<'EOF'
[greeter]
background=/usr/share/backgrounds/flynnisbored.svg
theme-name=Arc-Dark
icon-theme-name=Papirus-Dark
font-name=Comic Neue 11
indicators=~host;~spacer;~clock;~spacer;~session;~a11y;~power
clock-format=%a %d %b  %H:%M
EOF

# Automatic security updates on installed copies
mkdir -p config/includes.chroot/etc/apt/apt.conf.d
cat > config/includes.chroot/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF

# Open PDFs with Okular by default
cat > config/includes.chroot/etc/skel/.config/mimeapps.list <<'EOF'
[Default Applications]
application/pdf=org.kde.okular.desktop;
EOF

# ---------------------------------------------------------------
# 4. Branding hook (runs inside the image at build time)
# ---------------------------------------------------------------
mkdir -p config/hooks/normal
cat > config/hooks/normal/0100-branding.hook.chroot <<EOF
#!/bin/sh
set -e

# Identity (Debian's /etc/os-release is a symlink to /usr/lib/os-release)
cat > /usr/lib/os-release <<'OSR'
PRETTY_NAME="FlynnIsBored OS ${VERSION}"
NAME="FlynnIsBored OS"
VERSION_ID="${VERSION}"
VERSION="${VERSION} (Boredom 2.0)"
VERSION_CODENAME=boredom
ID=flynnisbored
ID_LIKE=debian
HOME_URL="https://example.com/flynnisbored"
OSR

printf 'FlynnIsBored OS ${VERSION} \\\\n \\\\l\n\n' > /etc/issue
printf 'FlynnIsBored OS ${VERSION}\n' > /etc/issue.net

cat > /etc/motd <<'MOTD'

  Welcome to FlynnIsBored OS 2.0 "Boredom 2.0".
  Feeling bored? Run:  imbored

MOTD

# Default live user "flynn" (password: live) - change after install!
echo "flynn:live" | chpasswd 2>/dev/null || true
EOF
chmod +x config/hooks/normal/0100-branding.hook.chroot

# ---------------------------------------------------------------
# 5. Build
# ---------------------------------------------------------------
echo "Building FlynnIsBored OS ${VERSION} (this takes a while and downloads ~1-2 GB)..."
lb build 2>&1 | tee build.log

ISO="$(ls -1 *.iso 2>/dev/null | head -n1 || true)"
if [[ -n "$ISO" ]]; then
  mv "$ISO" "$PWD/FlynnIsBored-OS-${VERSION}-amd64.iso"
  echo
  echo "Done! ISO: $WORKDIR/FlynnIsBored-OS-${VERSION}-amd64.iso"
else
  echo "Build finished but no ISO was found. Check build.log." >&2
  exit 1
fi
