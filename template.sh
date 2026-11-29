#!/bin/sh

apt update -y && apt upgrade -y

# popularity-contest sends the installed packages list to Debian
apt purge -y popularity-contest

# sway + every packages i need for my config to work
# lightdm              : light display manager (prompt for login/pass)
apt install -y sway xwayland network-manager dnscrypt-proxy \
               pulseaudio-utils xclip maim lightdm pipewire pipewire-pulse wireplumber \
               xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-wlr \
               xfce4-terminal alsa-utils rofi brightnessctl grim tumbler-plugins-extra

# flatpaks
apt install -y flatpak
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub io.gitlab.librewolf-community

# programs i need (UI)
apt install -y thunar mpv feh keepassxc

# sandbox exploit-prone programs (firejail ships profiles for them)
apt install -y firejail
for prog in mpv feh; do
    ln -sf /usr/bin/firejail /usr/local/bin/"$prog"
done


# set up my shell
apt install -y zsh figlet lolcat

# dev tools
# VSCodium (official deb repository)
apt install -y curl gpg
curl -fsSL https://gitlab.com/paulcarroty/vscodium-deb-rpm-repo/raw/master/pub.gpg \
    | gpg --dearmor --yes -o /usr/share/keyrings/vscodium-archive-keyring.gpg
printf 'Types: deb\nURIs: https://download.vscodium.com/debs\nSuites: vscodium\nComponents: main\nArchitectures: amd64 arm64\nSigned-by: /usr/share/keyrings/vscodium-archive-keyring.gpg\n' \
    > /etc/apt/sources.list.d/vscodium.sources
apt update -y
apt install -y codium

apt install -y git python3 python3-pip pipenv gcc

# get user information
USER_PASSWD="$(getent passwd 1000)"
USER_NAME=$(echo "$USER_PASSWD"|cut -d: -f1)
USER_HOME=$(echo "$USER_PASSWD"|cut -d: -f6)
USER_UID=$(echo "$USER_PASSWD"|cut -d: -f3)
USER_GID=$(echo "$USER_PASSWD"|cut -d: -f4)

echo "user home: $USER_HOME"
echo "user UID : $USER_UID"
echo "user GID : $USER_GID"

apt install -y passwd
chsh --shell /usr/bin/zsh "$USER_NAME"

# cache in RAM: caches are tmpfs (wiped at every reboot, RAM used only by actual content)
# noswap (kernel >= 6.4): cache content never written to disk
for cache_dir in "$USER_HOME/.cache" "$USER_HOME/.var/app/io.gitlab.librewolf-community/cache"; do
    mkdir -p "$cache_dir"
    if ! grep -q " $cache_dir tmpfs " /etc/fstab; then
        echo "tmpfs $cache_dir tmpfs rw,nosuid,nodev,noswap,size=2G,mode=700,uid=$USER_UID,gid=$USER_GID 0 0" >> /etc/fstab
    fi
done
# + clean files not used for 6h (rules in ~/.config/user-tmpfiles.d/)
systemctl --global enable systemd-tmpfiles-clean.timer

# !!FILE_SETUP!!

# remove what may already be on disk (logs, recent files list)
rm -rf /var/log/journal
rm -f "$USER_HOME/.local/share/recently-used.xbel"

# set home owner
chown -R "$USER_UID:$USER_GID" "$USER_HOME"

# reboot
systemctl reboot
