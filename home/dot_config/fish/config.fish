source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
function fish_greeting
end

# Yazi shortcut - opens Yazi
alias y='yazi'

# Yazi function - changes directory when you exit Yazi
function y
    set -l tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set -l cwd (cat $tmp)
        if test -n "$cwd" -a "$cwd" != "$PWD"
            cd "$cwd"
        end
    end
    rm -f "$tmp"
end

# Set default editor to LazyVim
set -gx EDITOR nvim
set -gx VISUAL nvim

# Nvim alias
alias n='nvim'

# Tmux aliases
alias t='tmux'
alias tq='tmux kill-session'
alias ta='tmux attach'
alias tn='tmux new-session -s'
alias tl='tmux list-sessions'

starship init fish | source
