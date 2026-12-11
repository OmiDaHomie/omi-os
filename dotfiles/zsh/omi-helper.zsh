# ==============================================================================
# Omi OS — Plain-English Zsh Error Helper (dotfiles/zsh/omi-helper.zsh)
# Helps newcomers to Arch Linux understand and fix common terminal errors with
# a friendly explanation and a single [Y/n] keypress:
#   1. Missing commands (`command_not_found_handler`) -> suggests & installs package
#   2. Stale `/var/lib/pacman/db.lck` lock -> safely clears when pacman isn't running
#   3. Outdated PGP keyring / signature errors -> refreshes `archlinux-keyring`
#   4. Stale mirror 404 errors -> refreshes mirrors with `reflector`
# ==============================================================================

typeset -g _OMI_CORAL=$'\e[1;38;2;255;107;74m'
typeset -g _OMI_GREEN=$'\e[1;38;2;86;211;154m'
typeset -g _OMI_AMBER=$'\e[1;38;2;242;184;102m'
typeset -g _OMI_MUTED=$'\e[38;2;156;163;181m'
typeset -g _OMI_RESET=$'\e[0m'

# ------------------------------------------------------------------------------
# 1. Plain-English Missing Command Handler
# ------------------------------------------------------------------------------
command_not_found_handler() {
    local missing_cmd="$1"
    shift
    local extra_args=("$@")

    printf '\n%s╭─ Omi Helper: Command Not Installed%s\n' "$_OMI_CORAL" "$_OMI_RESET"
    printf '%s│%s  The command %s%s%s is not installed on your PC yet.\n' "$_OMI_CORAL" "$_OMI_RESET" "$_OMI_AMBER" "$missing_cmd" "$_OMI_RESET"

    local pkg=""
    if command -v pkgfile >/dev/null 2>&1; then
        pkg="$(pkgfile -b -- "$missing_cmd" 2>/dev/null | head -n1)"
    elif command -v pacman >/dev/null 2>&1; then
        pkg="$(pacman -Fq "/usr/bin/$missing_cmd" 2>/dev/null | head -n1)"
    fi

    if [[ -n "$pkg" ]]; then
        printf '%s│%s  Good news: it comes in the official Arch package %s%s%s.\n' "$_OMI_CORAL" "$_OMI_RESET" "$_OMI_GREEN" "$pkg" "$_OMI_RESET"
        printf '%s╰─%s Install %s%s%s now and run your command? [Y/n] ' "$_OMI_CORAL" "$_OMI_RESET" "$_OMI_GREEN" "$pkg" "$_OMI_RESET"
        local reply=""
        read -rk1 reply
        printf '\n'
        if [[ -z "$reply" || "$reply" == $'\n' || "$reply" =~ ^[Yy]$ ]]; then
            sudo pacman -S --needed "$pkg" && "$missing_cmd" "${extra_args[@]}"
            return $?
        fi
    else
        printf '%s╰─%s Tip: Search the Arch + AUR software catalog with: %syay -Ss %s%s\n\n' \
            "$_OMI_CORAL" "$_OMI_RESET" "$_OMI_GREEN" "$missing_cmd" "$_OMI_RESET"
    fi
    return 127
}

# ------------------------------------------------------------------------------
# 2. Pacman & Yay Safety Wrapper (Stale Lock & Keyring Auto-Healer)
# ------------------------------------------------------------------------------
_omi_pkg_guard() {
    local tool="$1"
    shift

    # Pre-flight check: detect stale /var/lib/pacman/db.lck when no pkg manager is active
    if [[ -f /var/lib/pacman/db.lck ]]; then
        if ! pgrep -x "pacman" >/dev/null 2>&1 && ! pgrep -x "yay" >/dev/null 2>&1 && ! pgrep -x "paru" >/dev/null 2>&1; then
            printf '\n%s╭─ Omi Helper: Leftover Package Lock Detected%s\n' "$_OMI_AMBER" "$_OMI_RESET"
            printf '%s│%s  A previous update or install was interrupted, leaving %s/var/lib/pacman/db.lck%s.\n' "$_OMI_AMBER" "$_OMI_RESET" "$_OMI_CORAL" "$_OMI_RESET"
            printf '%s│%s  No package manager is running right now, so it is safe to unlock.\n' "$_OMI_AMBER" "$_OMI_RESET"
            printf '%s╰─%s Remove the stale lock file and continue? [Y/n] ' "$_OMI_AMBER" "$_OMI_RESET"
            local ans=""
            read -r ans
            if [[ "${ans:-Y}" =~ ^[Yy]$ ]]; then
                sudo rm -f /var/lib/pacman/db.lck
                printf '%s  ✓ Unlocked pacman database.%s\n\n' "$_OMI_GREEN" "$_OMI_RESET"
            else
                return 1
            fi
        fi
    fi

    local err_log
    err_log="$(mktemp /tmp/omi-pkg-err.XXXXXX)"

    if [[ "$tool" == "pacman" ]]; then
        command pacman "$@" 2> >(tee "$err_log" >&2)
    else
        command "$tool" "$@" 2> >(tee "$err_log" >&2)
    fi
    local exit_code=$?

    if (( exit_code != 0 )) && [[ -s "$err_log" ]]; then
        local err_text
        err_text="$(<"$err_log")"
        rm -f "$err_log"

        # Case A: Outdated / corrupted PGP keyring signatures
        if [[ "$err_text" == *"PGP signature"* || "$err_text" == *"unknown trust"* || "$err_text" == *"marginal trust"* ]]; then
            printf '\n%s╭─ Omi Helper: Outdated Security Keyring%s\n' "$_OMI_CORAL" "$_OMI_RESET"
            printf '%s│%s  Arch rejected a package because your security keys (archlinux-keyring) need refreshing.\n' "$_OMI_CORAL" "$_OMI_RESET"
            printf '%s╰─%s Refresh Arch security keys and run full upgrade? [Y/n] ' "$_OMI_CORAL" "$_OMI_RESET"
            local fix_keys=""
            read -r fix_keys
            if [[ "${fix_keys:-Y}" =~ ^[Yy]$ ]]; then
                sudo pacman -Sy --needed archlinux-keyring && sudo pacman-key --populate archlinux && sudo pacman -Syu
                return $?
            fi

        # Case B: Outdated mirror 404 / failed database sync
        elif [[ "$err_text" == *"404"* || "$err_text" == *"failed to retrieve some files"* ]]; then
            printf '\n%s╭─ Omi Helper: Out-of-Date Download Mirror%s\n' "$_OMI_CORAL" "$_OMI_RESET"
            printf '%s│%s  A download mirror had stale package links. Refreshing mirrors & package index fixes this.\n' "$_OMI_CORAL" "$_OMI_RESET"
            printf '%s╰─%s Refresh fastest mirrors with reflector and retry? [Y/n] ' "$_OMI_CORAL" "$_OMI_RESET"
            local fix_mir=""
            read -r fix_mir
            if [[ "${fix_mir:-Y}" =~ ^[Yy]$ ]]; then
                if command -v reflector >/dev/null 2>&1; then
                    sudo reflector --latest 15 --protocol https --sort rate --save /etc/pacman.d/mirrorlist
                fi
                [[ "$tool" == "pacman" ]] && sudo pacman -Syyu "$@" || command "$tool" -Syyu "$@"
                return $?
            fi
        fi
    else
        rm -f "$err_log"
    fi

    return $exit_code
}

# Wrap interactive yay / paru / sudo pacman calls seamlessly
if command -v yay >/dev/null 2>&1; then
    yay() { _omi_pkg_guard yay "$@"; }
fi
if command -v paru >/dev/null 2>&1; then
    paru() { _omi_pkg_guard paru "$@"; }
fi
omi-fix-pacman() {
    printf '%s[Omi Helper]%s Running full package manager health check...\n' "$_OMI_CORAL" "$_OMI_RESET"
    if [[ -f /var/lib/pacman/db.lck ]] && ! pgrep -x "pacman" >/dev/null 2>&1; then
        sudo rm -f /var/lib/pacman/db.lck
        printf '  ✓ Removed stale /var/lib/pacman/db.lck\n'
    fi
    sudo pacman -Sy --needed archlinux-keyring && sudo pacman-key --populate archlinux && sudo pacman -Syu
    printf '%s  ✓ Pacman database, keyring & system packages healthy!%s\n' "$_OMI_GREEN" "$_OMI_RESET"
}
