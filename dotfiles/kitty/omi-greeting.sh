#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Interactive Terminal Greeting (Fastfetch + Quick Keybind Hint)
# Source from ~/.bashrc or ~/.zshrc so fresh Kitty terminals welcome the user.
# ==============================================================================

# Only display in interactive terminals, once per top-level shell session
if [[ $- == *i* ]] && [[ -z "${OMI_GREETED:-}" ]]; then
    export OMI_GREETED=1
    if command -v fastfetch >/dev/null 2>&1; then
        fastfetch --config "$HOME/.config/fastfetch/config.jsonc" 2>/dev/null || fastfetch
    else
        printf '\n  \033[1;38;2;255;107;74m● Omi OS\033[0m \033[38;2;156;163;181m— Zero-Friction Hyprland Desktop\033[0m\n'
    fi
    printf '  \033[38;2;140;148;168mTip: Tap \033[1;38;2;236;239;246mSuper\033[0;38;2;140;148;168m for Apps · \033[1;38;2;236;239;246mSuper + ?\033[0;38;2;140;148;168m for Keybind Cheat Sheet · Drag any border to resize.\033[0m\n\n'
fi
