# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — Zsh Terminal Integration
# Provides:
#   - FluxLinux-inspired Obsidian theme, command syntax highlighting & autosuggestions
#   - Independent Pokémon UI welcome screen (gterm config pokemonui true|false)
#   - Independent GanOS Prompt (gterm config bettertmnal true|false)
#   - Strict precedence: User (~/.config/ganos/gterm.conf) overrides System (/etc/ganos/gterm.conf)

# Never interfere with non-interactive shells (scp, rsync, automation)
[[ -o interactive ]] || return 0

_ganos_read_gterm_conf() {
    GANOS_POKEMONUI="true"
    GANOS_BETTERTMNAL="true"
    GANOS_EFFECTS="true"
    GANOS_SYSINFO="true"

    local f line key val
    for f in "/etc/ganos/gterm.conf" "${XDG_CONFIG_HOME:-$HOME/.config}/ganos/gterm.conf"; do
        [[ -r "$f" ]] || continue
        while IFS= read -r line || [[ -n "$line" ]]; do
            line="${line%%#*}"
            line="${line#"${line%%[![:space:]]*}"}"
            line="${line%"${line##*[![:space:]]}"}"
            [[ "$line" == *=* ]] || continue
            key="${line%%=*}"
            val="${line#*=}"
            case "$key" in
                pokemonui)   [[ "$val" == "true" || "$val" == "false" ]] && GANOS_POKEMONUI="$val" ;;
                bettertmnal) [[ "$val" == "true" || "$val" == "false" ]] && GANOS_BETTERTMNAL="$val" ;;
                effects)     [[ "$val" == "true" || "$val" == "false" ]] && GANOS_EFFECTS="$val" ;;
                sysinfo)     [[ "$val" == "true" || "$val" == "false" ]] && GANOS_SYSINFO="$val" ;;
            esac
        done < "$f"
    done
}

_ganos_read_gterm_conf

# Smart Zsh completion & history
HISTFILE="${HOME}/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE SHARE_HISTORY AUTO_CD INTERACTIVE_COMMENTS PROMPT_SUBST

autoload -Uz compinit
compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zcompdump-${HOST}" 2>/dev/null || compinit -u
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# Useful keybindings (Home/End/Delete/Ctrl+Arrows)
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# Enable FZF fuzzy history/file completion if installed
[[ -r /usr/share/doc/fzf/examples/key-bindings.zsh ]] && source /usr/share/doc/fzf/examples/key-bindings.zsh
[[ -r /usr/share/doc/fzf/examples/completion.zsh ]] && source /usr/share/doc/fzf/examples/completion.zsh

# Enable FluxLinux-style inline autosuggestions (Debian zsh-autosuggestions)
if [[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=244'
    source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
fi

# Enable real-time command syntax highlighting (Debian zsh-syntax-highlighting)
if [[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    typeset -A ZSH_HIGHLIGHT_STYLES
    ZSH_HIGHLIGHT_STYLES[command]='fg=cyan,bold'
    ZSH_HIGHLIGHT_STYLES[builtin]='fg=141,bold'
    ZSH_HIGHLIGHT_STYLES[alias]='fg=51,bold'
    ZSH_HIGHLIGHT_STYLES[path]='fg=183,underline'
    ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=red,bold'
    source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

# GanOS Prompt (`gterm config bettertmnal true|false`)
_ganos_prompt_refresh() {
    _ganos_read_gterm_conf
    local sym='$'
    [[ $EUID -eq 0 ]] && sym='#'

    if [[ "$GANOS_BETTERTMNAL" == "true" ]]; then
        if [[ $EUID -eq 0 ]]; then
            PROMPT=$'%F{141}%B[GanOS]%b%f %F{203}%B%n@%m%b%f\n%F{203}%B#%b%f '
        else
            PROMPT=$'%F{141}%B[GanOS]%b%f %F{51}%B%n@%m%b%f\n%F{177}%B$%b%f '
        fi
    else
        PROMPT="%n@%m:%~${sym} "
    fi
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _ganos_prompt_refresh
_ganos_prompt_refresh

# Colored ls/grep helpers
alias ls='ls --color=auto'
alias ll='ls -alF --color=auto'
alias grep='grep --color=auto'

# Show GanOS Welcome / Pokémon UI once per interactive shell instance
if [[ -z "${_GANOS_WELCOME_SHOWN:-}" && -x /usr/libexec/ganos-term-welcome ]]; then
    _GANOS_WELCOME_SHOWN=1
    /usr/libexec/ganos-term-welcome
fi
