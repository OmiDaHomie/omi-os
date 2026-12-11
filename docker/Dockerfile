# ==============================================================================
# Omi OS — Live Browser-Streamed Test Container (Arch Linux + Hyprland + Quickshell)
# Streams real headless Hyprland & Quickshell over WayVNC + noVNC on port 6080
# ==============================================================================
FROM archlinux:latest

# Refresh Arch mirrors/keyring and install real Hyprland + Quickshell + Omi apps
RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm --needed \
        sudo \
        dbus \
        seatd \
        mesa \
        libglvnd \
        pixman \
        wayland \
        wayland-protocols \
        xorg-xwayland \
        hyprland \
        quickshell \
        wayvnc \
        qt6-base \
        qt6-declarative \
        qt6-wayland \
        qt6-svg \
        kitty \
        foot \
        dolphin \
        kio-extras \
        breeze \
        breeze-icons \
        galculator \
        rofi \
        fastfetch \
        swaybg \
        wl-clipboard \
        cliphist \
        jq \
        librsvg \
        procps-ng \
        htop \
        git \
        python \
        iproute2 \
        xdg-utils \
        inter-font \
        ttf-jetbrains-mono-nerd \
        noto-fonts \
        papirus-icon-theme \
        adwaita-icon-theme \
        gnome-themes-extra \
        gsettings-desktop-schemas && \
    pacman -Scc --noconfirm

# Install lightweight HTML5 noVNC + websockify bridge
RUN git clone --depth 1 https://github.com/novnc/noVNC.git /opt/novnc && \
    git clone --depth 1 https://github.com/novnc/websockify.git /opt/novnc/utils/websockify && \
    ln -sf /opt/novnc/vnc.html /opt/novnc/index.html

# Create unprivileged 'omi' desktop user
RUN useradd -m -u 1000 -G wheel,video,audio,input -s /bin/bash omi && \
    echo "%wheel ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/00-omi && \
    chmod 440 /etc/sudoers.d/00-omi

# Copy Omi OS dotfiles and shell config
COPY --chown=omi:omi dotfiles/ /home/omi/.config/
COPY --chown=omi:omi archiso/airootfs/etc/skel/.bashrc /home/omi/.bashrc
COPY docker/entrypoint.sh /usr/local/bin/omi-entrypoint.sh

RUN sed -i 's/\r$//' /usr/local/bin/omi-entrypoint.sh /home/omi/.bashrc && \
    find /home/omi/.config -type f \( -name "*.sh" -o -name "*.conf" -o -name "*.qml" \) -exec sed -i 's/\r$//' {} + && \
    chmod +x /usr/local/bin/omi-entrypoint.sh \
        /home/omi/.config/hypr/scripts/*.sh \
        /home/omi/.config/hypr/wallpapers/apply-wallpaper.sh \
        /home/omi/.config/kitty/omi-greeting.sh

EXPOSE 6080

ENTRYPOINT ["/usr/local/bin/omi-entrypoint.sh"]
