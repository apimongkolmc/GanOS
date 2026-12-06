# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — Bash / POSIX Shell Integration for GanOS Terminal
# Works identically on User Edition, Server Edition, and headless SSH sessions.

# Only run for interactive shells (never break scp, rsync, or non-interactive scripts)
case "$-" in
    *i*) ;;
    *) return 0 2>/dev/null || exit 0 ;;
esac

# If running under Zsh, let /etc/zsh/zshrc.d/90-ganos-terminal.zsh handle it
if [ -n "${ZSH_VERSION:-}" ]; then
    return 0 2>/dev/null || exit 0
fi

_ganos_load_gterm_conf() {
    GANOS_POKEMONUI="true"
    GANOS_BETTERTMNAL="true"

    for _f in "/etc/ganos/gterm.conf" "${XDG_CONFIG_HOME:-$HOME/.config}/ganos/gterm.conf"; do
        [ -r "$_f" ] || continue
        while IFS='=' read -r _k _v; do
            _k="$(printf '%s' "$_k" | sed 's/#.*//;s/^[[:space:]]*//;s/[[:space:]]*$//')"
            _v="$(printf '%s' "$_v" | sed 's/#.*//;s/^[[:space:]]*//;s/[[:space:]]*$//')"
            case "$_k" in
                pokemonui)   [ "$_v" = "true" -o "$_v" = "false" ] && GANOS_POKEMONUI="$_v" ;;
                bettertmnal) [ "$_v" = "true" -o "$_v" = "false" ] && GANOS_BETTERTMNAL="$_v" ;;
            esac
        done < "$_f"
    done
}

_ganos_set_bash_prompt() {
    _ganos_load_gterm_conf
    if [ "${GANOS_BETTERTMNAL}" = "true" ]; then
        if [ "$(id -u)" -eq 0 ]; then
            PS1='\[\e[1;38;5;141m\][GanOS]\[\e[0m\] \[\e[1;38;5;203m\]\u@\h\[\e[0m\]\n\[\e[1;38;5;203m\]#\[\e[0m\] '
        else
            PS1='\[\e[1;38;5;141m\][GanOS]\[\e[0m\] \[\e[1;38;5;51m\]\u@\h\[\e[0m\]\n\[\e[1;38;5;177m\]$\[\e[0m\] '
        fi
    else
        if [ "$(id -u)" -eq 0 ]; then
            PS1='\u@\h:\w# '
        else
            PS1='\u@\h:\w$ '
        fi
    fi
}

if [ -n "${BASH_VERSION:-}" ]; then
    PROMPT_COMMAND="_ganos_set_bash_prompt${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
    _ganos_set_bash_prompt
    bind 'set colored-stats on' 2>/dev/null || true
    bind 'set show-all-if-ambiguous on' 2>/dev/null || true
    bind 'set completion-ignore-case on' 2>/dev/null || true
fi

if [ -z "${_GANOS_WELCOME_SHOWN:-}" ] && [ -x /usr/libexec/ganos-term-welcome ]; then
    _GANOS_WELCOME_SHOWN=1
    /usr/libexec/ganos-term-welcome
fi
