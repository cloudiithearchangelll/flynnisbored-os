# FlynnIsBored OS

A Debian 13 (trixie) based Linux distro with the XFCE desktop, custom branding, a Calamares installer and its own signature command.

## Build it

You need a Debian or Ubuntu machine (a VM is fine), about 15 GB of free disk space and an internet connection.

```bash
chmod +x build.sh
sudo ./build.sh
```

The script installs `live-build` if needed, then produces `flynnisbored-build/FlynnIsBored-OS-1.0-amd64.iso`.

## Try it

```bash
qemu-system-x86_64 -m 4G -enable-kvm -cdrom FlynnIsBored-OS-1.0-amd64.iso
```

Or flash it to a USB stick with Balena Etcher or `dd`.

## What you get

- Name, version and codename: FlynnIsBored OS 1.0 "Boredom" (`/etc/os-release`, login banner, MOTD)
- XFCE desktop with a custom wallpaper
- Calamares graphical installer
- Firefox, git, vim, htop, fastfetch and more
- `imbored`, a command that suggests something to do
- Live user: `flynn`, password `live` (change it after installing)

## Customising

- Add or remove software: edit the package list in `build.sh` (section 2)
- Change the branding: edit the `os-release` and wallpaper sections
- Change the name or version: search and replace "FlynnIsBored" and "1.0"
