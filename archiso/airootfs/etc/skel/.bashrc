# ~/.bashrc — Omi OS Default Shell Configuration
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias ll='ls -lah --color=auto'
alias grep='grep --color=auto'

PS1='\[\e[1;38;2;255;107;74m\]\u@omi\[\e[0m\] \[\e[38;2;163;171;192m\]\w\[\e[0m\] \[\e[1;38;2;224;90;54m\]❯\[\e[0m\] '

if [[ -f "$HOME/.config/kitty/omi-greeting.sh" ]]; then
    # shellcheck disable=SC1091
    source "$HOME/.config/kitty/omi-greeting.sh"
fi
