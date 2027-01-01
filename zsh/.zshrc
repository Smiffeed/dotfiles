# Auto-start tmux. Must run before the p10k instant prompt below, which hides the terminal from tmux.
if command -v tmux &> /dev/null && [ -z "$TMUX" ] && [[ $- == *i* ]] && [ "$TERM_PROGRAM" != "vscode" ]; then
    tmux new-session -A -s main && exit
fi

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Prevent cachyos-config from executing `pacman -Qtdq` on every shell startup via double-quoted alias
if [[ -r /usr/share/cachyos-zsh-config/cachyos-config.zsh ]]; then
  pacman() { :; }
  source /usr/share/cachyos-zsh-config/cachyos-config.zsh
  unfunction pacman
  alias cleanup='sudo pacman -Rsn $(pacman -Qtdq)'
fi
export PATH="$HOME/.npm-global/bin:$PATH"

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# BEGIN ocx
[ -f "$HOME/.ocx/env.sh" ] && . "$HOME/.ocx/env.sh"
# END ocx

# Initialize zoxide (smart cd)
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh)"
fi

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# GitHub Clone Alias Function
ghclone() {
    if [ -z "$1" ]; then
        echo "Usage: ghclone <search-term>"
        return 1
    fi
    gh repo list | grep -i "$1" | awk '{print $1}' | xargs -I {} gh repo clone {}
}

# Save image from Wayland clipboard to current directory
paste-img() {
    local filename="Pasted_Image_$(date +%Y%m%d_%H%M%S).png"
    if wl-paste -t image/png > "$filename" 2>/dev/null; then
        echo "Image saved as $filename"
    else
        echo "No image found in clipboard!"
        rm "$filename" 2>/dev/null
    fi
}

export EDITOR=${EDITOR:-nvim}
export VISUAL=${VISUAL:-$EDITOR}

# Disable Forge CLI spinner spam (ora checks is-interactive / CI env var)
forge() {
    CI=1 command forge "$@"
}

# Hermes Agent command
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac
