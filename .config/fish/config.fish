# Remote Linux machines get their tools from mise (see remote/setup.sh).
if test (uname) = Linux
    fish_add_path -g ~/.local/bin ~/.local/share/mise/shims ~/.cargo/bin
end

starship init fish | source

if status is-interactive
    # Commands to run in interactive sessions can go here
    zoxide init fish | source

    # Option+Left/Right arrive as modified arrow sequences (see Ghostty config);
    # map them to word movement.
    bind \e\[1\;3D backward-word
    bind \e\[1\;3C forward-word

    # Option+Y: preview the file path under the cursor with bat, then return
    # to the half-typed command. (Rex's cmd+y Quick Looks paths on screen.)
    function __preview_file_at_cursor
        set -lx PAGER "bat --paging=always"
        __fish_preview_current_file
    end
    bind alt-y __preview_file_at_cursor
end

abbr -a -- vim nvim
abbr -a -- ls eza
abbr -a -- cat bat
abbr -a -- cd z
abbr -a -- grep rg
abbr -a -- top btm
abbr -a -- du dust
alias ll='eza -lbG --git'

function tuicr
    set -l appearance (defaults read -g AppleInterfaceStyle 2>/dev/null)
    if test "$appearance" = Dark
        command tuicr --theme gruvbox-dark $argv
    else
        command tuicr --theme gruvbox-light $argv
    end
end

function gh
    if test (count $argv) -gt 0; and test "$argv[1]" = dash
        set -l appearance (defaults read -g AppleInterfaceStyle 2>/dev/null)
        if test "$appearance" = Dark
            command gh $argv --config "$HOME/.config/gh-dash/themes/gruvbox-dark.yml"
        else
            command gh $argv --config "$HOME/.config/gh-dash/themes/gruvbox-light.yml"
        end
    else
        command gh $argv
    end
end

function jfind --description 'Search my jj commits'
    argparse 'd/description=' 'days=' h/help -- $argv
    or return 2

    if set -q _flag_help
        echo 'Usage: jfind [-d|--description] <message> [days]'
        echo '       jfind -d <message> [--days <days>]'
        return
    end

    set -l message
    if set -q _flag_description
        set message $_flag_description
    else if test (count $argv) -ge 1
        set message $argv[1]
        set -e argv[1]
    else
        echo 'jfind: a commit description is required' >&2
        return 2
    end

    set -l days 365
    if set -q _flag_days
        set days $_flag_days
    else if test (count $argv) -eq 1
        set days $argv[1]
    else if test (count $argv) -gt 1
        echo 'Usage: jfind [-d|--description] <message> [days]' >&2
        return 2
    end

    if not string match --quiet --regex '^[1-9][0-9]*$' -- $days
        echo 'jfind: days must be a positive integer' >&2
        return 2
    end

    set message (string replace --all '\\' '\\\\' -- $message)
    set message (string replace --all '"' '\"' -- $message)
    jj log --no-graph -r "mine() & description(substring-i:\"$message\") & author_date(after:\"$days days ago\")"
end

# Additional jj abbreviations adapted from Oliver Nguyen's workflow.
# Fisher's kapsmudit/plugin-jj provides the rest of the `j*` abbreviations.
abbr -a -- jab 'jj absorb'
abbr -a -- 'jn+' 'jj new -A @'
abbr -a -- jn- 'jj new -B @'
abbr -a -- jrs 'jj restore'
abbr -a -- js 'jj status'
abbr -a -- jss 'jj show @ --summary'
abbr -a -- jjs 'jj show @ --summary'
abbr -a -- 'j+' 'jj next'
abbr -a -- 'j++' 'jj next 2'
abbr -a -- 'j+++' 'jj next 3'
abbr -a -- 'j++++' 'jj next 4'
abbr -a -- 'j+2' 'jj next 2'
abbr -a -- 'j+3' 'jj next 3'
abbr -a -- 'j+4' 'jj next 4'
abbr -a -- 'j+5' 'jj next 5'
abbr -a -- 'j+6' 'jj next 6'
abbr -a -- j- 'jj prev'
abbr -a -- j-- 'jj prev 2'
abbr -a -- j--- 'jj prev 3'
abbr -a -- j---- 'jj prev 4'
abbr -a -- j-2 'jj prev 2'
abbr -a -- j-3 'jj prev 3'
abbr -a -- j-4 'jj prev 4'
abbr -a -- j-5 'jj prev 5'
abbr -a -- j-6 'jj prev 6'

# Abbreviations for nextest
alias ct='cargo nextest run'
alias ctp='cargo nextest run -p'
alias ctdd='cargo nextest run --no-fail-fast --no-capture -p tpuf-engine --test=datadriven_tests'
alias k=kubectl

set -gx KUBE_EDITOR nvim
set -gx K9S_CONFIG_DIR "$HOME/.config/k9s"
set -gx FX_THEME 2
