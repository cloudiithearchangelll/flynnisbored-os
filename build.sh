#!/usr/bin/env bash
# FlynnIsBored OS - build script
# Builds a bootable live ISO (Debian 13 "trixie" + XFCE) with custom branding.
# Run on a Debian/Ubuntu machine (or VM) with internet access:
#   sudo ./build.sh
set -euo pipefail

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
# Desktop
xfce4
xfce4-goodies
lightdm
lightdm-gtk-greeter
network-manager-gnome
firefox-esr
# Installer (lets people install FlynnIsBored OS to disk)
calamares
calamares-settings-debian
# Everyday tools
sudo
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
mousepad
# Hardware support
firmware-linux
firmware-misc-nonfree
EOF

# ---------------------------------------------------------------
# 3. Files baked into the image
# ---------------------------------------------------------------
mkdir -p config/includes.chroot/usr/local/bin
mkdir -p config/includes.chroot/usr/share/backgrounds
mkdir -p config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml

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
)
choice="${ideas[RANDOM % ${#ideas[@]}]}"
if command -v cowsay >/dev/null 2>&1; then
  cowsay "Bored? $choice."
else
  echo "Bored? $choice."
fi
EOF
chmod +x config/includes.chroot/usr/local/bin/imbored

# Wallpaper
cat > config/includes.chroot/usr/share/backgrounds/flynnisbored.svg <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#1b1033"/>
      <stop offset="1" stop-color="#0b3a5b"/>
    </linearGradient>
  </defs>
  <rect width="1920" height="1080" fill="url(#bg)"/>
  <g fill="none" stroke="#ffffff" stroke-opacity="0.06" stroke-width="2">
    <circle cx="1500" cy="250" r="320"/><circle cx="1500" cy="250" r="220"/>
    <circle cx="300" cy="900" r="260"/><circle cx="300" cy="900" r="160"/>
  </g>
  <text x="960" y="520" text-anchor="middle" font-family="DejaVu Sans, sans-serif"
        font-size="120" font-weight="700" fill="#ffffff">FlynnIsBored</text>
  <text x="960" y="610" text-anchor="middle" font-family="DejaVu Sans Mono, monospace"
        font-size="48" fill="#7fd6ff">OS</text>
  <text x="960" y="700" text-anchor="middle" font-family="DejaVu Sans, sans-serif"
        font-size="28" fill="#ffffff" fill-opacity="0.6">type "imbored" in a terminal</text>
</svg>
EOF

# Default wallpaper for new users
cat > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml <<'EOF'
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

# ---------------------------------------------------------------
# 4. Branding hook (runs inside the image at build time)
# ---------------------------------------------------------------
mkdir -p config/hooks/normal
cat > config/hooks/normal/0100-branding.hook.chroot <<'EOF'
#!/bin/sh
set -e

# Identity (Debian's /etc/os-release is a symlink to /usr/lib/os-release)
cat > /usr/lib/os-release <<'OSR'
PRETTY_NAME="FlynnIsBored OS 1.0"
NAME="FlynnIsBored OS"
VERSION_ID="1.0"
VERSION="1.0 (Boredom)"
VERSION_CODENAME=boredom
ID=flynnisbored
ID_LIKE=debian
HOME_URL="https://example.com/flynnisbored"
OSR

printf 'FlynnIsBored OS 1.0 \\n \\l\n\n' > /etc/issue
printf 'FlynnIsBored OS 1.0\n' > /etc/issue.net

cat > /etc/motd <<'MOTD'

  Welcome to FlynnIsBored OS.
  Feeling bored? Run:  imbored

MOTD

# Default live user "flynn" gets sudo (password: live) - change after install!
echo "flynn:live" | chpasswd 2>/dev/null || true
EOF
chmod +x config/hooks/normal/0100-branding.hook.chroot

# ---------------------------------------------------------------
# 5. Build
# ---------------------------------------------------------------
echo "Building FlynnIsBored OS (this takes a while and downloads ~1-2 GB)..."
lb build 2>&1 | tee build.log

ISO="$(ls -1 *.iso 2>/dev/null | head -n1 || true)"
if [[ -n "$ISO" ]]; then
  mv "$ISO" "$PWD/FlynnIsBored-OS-1.0-amd64.iso"
  echo
  echo "Done! ISO: $WORKDIR/FlynnIsBored-OS-1.0-amd64.iso"
  echo "Test it with:  qemu-system-x86_64 -m 4G -enable-kvm -cdrom FlynnIsBored-OS-1.0-amd64.iso"
else
  echo "Build finished but no ISO was found. Check build.log." >&2
  exit 1
fi
