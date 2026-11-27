if status is-interactive
    set -g fish_cursor_default block
    set -g fish_cursor_insert line
    set -g fish_cursor_visual block
    set -g fish_cursor_replace underscore
    set -g fish_cursor_replace_one underscore
    set -g fish_cursor_external block
    fish_vi_key_bindings
end

source ~/.config/dotfiles/fish-base.fish
if status is-interactive
    bind -M default ctrl-r redo
end
