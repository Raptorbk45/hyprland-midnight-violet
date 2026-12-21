source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end


# Added by Antigravity CLI installer
set -gx PATH "$HOME/.local/bin" $PATH

# opencode
fish_add_path $HOME/.opencode/bin

# Prompt: Starship
if status is-interactive
    starship init fish | source
end
