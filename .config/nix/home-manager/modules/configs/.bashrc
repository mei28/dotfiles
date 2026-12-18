# Guard: some dirs (e.g. ~/Documents/*) block getcwd() for Nix/Homebrew binaries
# due to macOS TCC. Run all init commands from $HOME, then restore the original dir.
_bashrc_saved_pwd="$PWD"
builtin cd "$HOME"

# PATH に未登録のときだけ追加する。hm-session-vars.sh や launchd が既に
# 通しているパスを無条件に再追加すると PATH が重複して伸び続けるため。
path_prepend() {
    [ -n "$1" ] || return 0
    case ":$PATH:" in
        *":$1:"*) ;;
        *) export PATH="$1:$PATH" ;;
    esac
}
path_append() {
    [ -n "$1" ] || return 0
    case ":$PATH:" in
        *":$1:"*) ;;
        *) export PATH="$PATH:$1" ;;
    esac
}

# Set PATH, MANPATH, etc., for Homebrew.
if [ -e /opt/homebrew/bin/brew ]
then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# nix
if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
    . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
fi
if type nix &> /dev/null; then
    # NOTE: "~" does not expand inside double quotes; use $HOME
    path_prepend "$HOME/.nix-profile/bin"
fi

# .bashrc
#========#
# COMMON #
#========#

# git jump
# git highlight
if [ -e ~/.nix-profile/share/git/contrib ]; then
    export GIT_CONTRIB_PATH=~/.nix-profile/share/git/contrib
elif [ -e /usr/local/share/git-core/contrib ]; then
    export GIT_CONTRIB_PATH=/usr/local/share/git-core/contrib
elif [ -e /opt/homebrew/share/git-core/contrib ]; then
    export GIT_CONTRIB_PATH=/opt/homebrew/share/git-core/contrib
elif [ -e /usr/share/doc/git/contrib ]; then
    export GIT_CONTRIB_PATH=/usr/share/git/contrib
fi

path_append "$GIT_CONTRIB_PATH/git-jump"
path_append "$GIT_CONTRIB_PATH/diff-highlight"

# prompt
if [ -e $GIT_CONTRIB_PATH/completion/git-prompt.sh ]; then
    GIT_PS1_SHOWDIRTYSTATE=true
    GIT_PS1_SHOWUNTRACKEDFILES=true
    GIT_PS1_SHOWSTASHSTATE=true
    GIT_PS1_SHOWUPSTREAM=auto
    source $GIT_CONTRIB_PATH/completion/git-prompt.sh
    GIT_PROMPT_EXIST=true
else
    GIT_PROMPT_EXIST=false
fi


replace_home_with_tilde() {
    local path="$1"
    local home="$HOME"

    if [[ "$path" == "$home"* ]]; then
        echo "~${path#$home}"
    else
        echo "$path"
    fi
}

function shorten_path {
    local path=$(replace_home_with_tilde "$PWD")
    local max_len=20
    local path_len=${#path}

    if (( path_len <= max_len )); then
        echo "$path"
        return
    fi

    local IFS='/'
    read -ra segments <<< "$path"

    local new_segments=("${segments[@]}")
    local total_len=$path_len
    local last_index=$(( ${#segments[@]} - 1 ))

    for (( i=1; i<last_index; i++ )); do
        if (( total_len <= max_len )); then
            break
        fi
        local original_len=${#new_segments[i]}
        local shortened_len=3
        new_segments[i]="${new_segments[i]:0:$shortened_len}"
        total_len=$(( total_len - original_len + shortened_len ))
    done

    local shortened_path
    shortened_path=$(IFS='/'; echo "${new_segments[*]}")

    echo "$shortened_path"
}

# Define color variables
RESET='\[\e[0m\]'
BLACK='\[\e[0;30m\]'
RED='\[\e[0;31m\]'
GREEN='\[\e[0;32m\]'
YELLOW='\[\e[0;33m\]'
BLUE='\[\e[0;34m\]'
MAGENTA='\[\e[0;35m\]'
CYAN='\[\e[0;36m\]'
WHITE='\[\e[0;37m\]'

# Bold colors
BOLD_BLACK='\[\e[1;30m\]'
BOLD_RED='\[\e[1;31m\]'
BOLD_GREEN='\[\e[1;32m\]'
BOLD_YELLOW='\[\e[1;33m\]'
BOLD_BLUE='\[\e[1;34m\]'
BOLD_MAGENTA='\[\e[1;35m\]'
BOLD_CYAN='\[\e[1;36m\]'
BOLD_WHITE='\[\e[1;37m\]'

# Background colors
BG_YELLOW='\[\e[43m\]'
BG_MAGENTA='\[\e[45m\]'

function set_prompt {
    local ps1_prefix=""
    local ps1_suffix=""
    path=$(shorten_path)

    if $GIT_PROMPT_EXIST; then
        ps1_suffix="${BLUE}${path} ${GREEN}$(__git_ps1 "(%s)")${WHITE}\$${RESET} "
    else
        ps1_suffix="${BLUE}${path} ${WHITE}\$${RESET} "
    fi

    # A Rex pane on a Linux host is opened from the Mac app, and its shell is
    # started by the Rex server, so SSH_CONNECTION is empty there. REX also wins
    # when SSH_CONNECTION is set. $OSTYPE avoids a fork per prompt.
    if [[ $OSTYPE == linux* && -n $REX_BLOCK ]]; then
        ps1_prefix="${BOLD_BLACK}${BG_MAGENTA} REX ${RESET} "
    elif [[ ! -z $SSH_CONNECTION ]]; then
        ps1_prefix="${BOLD_BLACK}${BG_YELLOW} SSH ${RESET} "
    fi

    if [ -f /.dockerenv ]; then
        ps1_prefix="${ps1_prefix}${BOLD_BLUE}🐳${RESET}"
    fi

    if [[ -n "$VIRTUAL_ENV" ]]; then
        ps1_prefix="(`basename \"$VIRTUAL_ENV\"`)"$ps1_prefix
    fi

    if [[ -n "$IN_NIX_SHELL" && "$IN_NIX_SHELL" == "impure" ]]; then
        ps1_prefix="${ps1_prefix}${BOLD_GREEN}🧊${RESET} "
    fi

    # WezTerm Shell Integration: OSC 133 markers
    if [[ "$TERM_PROGRAM" == "WezTerm" ]]; then
        local osc_prompt_start='\[\033]133;A\007\]'
        local osc_input_start='\[\033]133;B\007\]'
        PS1="${osc_prompt_start}${ps1_prefix}${ps1_suffix}${osc_input_start}"
    else
        PS1="${ps1_prefix}${ps1_suffix}"
    fi
}


function add_line {
    if [[ -z "${PS1_NEWLINE_LOGIN}" ]]; then
        PS1_NEWLINE_LOGIN=true
    else
        printf '\n'
    fi
}

# OSC 7: report cwd so terminals open new tabs/panes in the current directory.
# WezTerm can read the process cwd on macOS, but Ghostty (embedded by cmux)
# relies on OSC 7. Emitted for every terminal; ignored by those that don't parse it.
__osc7_cwd() {
    local enc="" c i
    for (( i=0; i<${#PWD}; i++ )); do
        c="${PWD:i:1}"
        case "$c" in
            [-_.~a-zA-Z0-9/]) enc+="$c" ;;
            *) printf -v c '%%%02X' "'$c"; enc+="$c" ;;
        esac
    done
    printf '\033]7;file://%s%s\033\\' "${HOSTNAME}" "$enc"
}

# Applications that turn on mouse or focus reporting are responsible for turning
# it back off when they exit. One killed mid-flight never gets the chance -- an
# ssh session dropped by a sleep/wake cycle is the usual culprit -- and the
# terminal keeps encoding wheel, click and focus events as escape sequences that
# the shell then echoes as literal text.
#
# The prompt is the one moment where no foreground application owns those modes,
# so disabling them here is always safe. Turning off every tracking mode (9,
# 1000-1003) stops the reports regardless of which encoding (1005/1006/1015/1016)
# was negotiated; 1004 is focus reporting, which is independent of the rest.
#
# Other modes that make the terminal send text unasked are left on the same way.
# In-band resize (2048) reports every window resize as `ESC [48;...t`, and color
# scheme updates (2031) report a light/dark switch as `ESC [?997;1n`.
#
# Key encodings are left behind too. A remote TUI that turned on the kitty
# keyboard protocol and lost its connection leaves ctrl+p arriving as
# `ESC [112;5u`, which readline half-consumes and prints as `2;5u`. `CSI = 0 u`
# clears the kitty flags, and `CSI > 4;0 m` turns off xterm's modifyOtherKeys,
# which WezTerm supports and Rex ignores. The terminal keeps kitty flags per
# screen (main and alternate) and this clears only the one showing, so a prompt
# after a later screen switch clears the other.
__reset_input_reporting() {
    # mouse tracking and focus
    printf '\033[?9l\033[?1000l\033[?1001l\033[?1002l\033[?1003l\033[?1004l'
    # in-band resize and color scheme updates
    printf '\033[?2048l\033[?2031l'
    # key encodings: kitty keyboard flags, xterm modifyOtherKeys
    printf '\033[=0u\033[>4;0m'
}

# A TUI that dies mid-flight also leaves the display in its state: the cursor
# hidden (25), or synchronized output (2026) on, so the terminal holds back
# drawing until it gives up waiting. Both are safe to undo at the prompt.
# The alternate screen (1049) is left alone: leaving it also restores the cursor
# saved when it was entered (as DECRC does), so sending it at every prompt could
# move the prompt to wherever a cursor was last saved. Run `tput rmcup` by hand
# when a dropped session leaves the screen stuck there.
__reset_display_modes() {
    printf '\033[?25h\033[?2026l'
}

# WezTerm Shell Integration: OSC 133;D (command end) and OSC 133;C (command start)
if [[ "$TERM_PROGRAM" == "WezTerm" ]]; then
    __wezterm_osc() { printf "\033]%s\007" "$1"; }

    __wezterm_cmd_executed=""
    # Guard so the DEBUG trap does not fire 133;C while PROMPT_COMMAND
    # is running (otherwise nested commands inside set_prompt etc. would
    # emit 133;C before the user's actual command runs, causing the user's
    # output to be classified as Input by terminals that consume OSC 133).
    __wezterm_in_prompt=""

    __wezterm_precmd() {
        local exit_code=$?
        if [[ -n "$__wezterm_cmd_executed" ]]; then
            __wezterm_osc "133;D;$exit_code"
        fi
        __wezterm_cmd_executed=""
    }

    __wezterm_preexec() {
        [[ -n "$__wezterm_in_prompt" ]] && return
        [[ -n "$COMP_LINE" ]] && return
        [[ "$BASH_COMMAND" == *"__wezterm_"* ]] && return
        [[ "$BASH_COMMAND" == "set_prompt"* ]] && return
        [[ "$BASH_COMMAND" == "add_line"* ]] && return
        if [[ -z "$__wezterm_cmd_executed" ]]; then
            __wezterm_osc "133;C"
            __wezterm_cmd_executed="1"
        fi
    }

    trap '__wezterm_preexec' DEBUG
    # __reset_input_reporting stays after __wezterm_precmd: precmd is the element
    # that reads $?, so nothing new goes in front of it.
    PROMPT_COMMAND='__wezterm_in_prompt=1; __wezterm_precmd; __reset_input_reporting; __reset_display_modes; set_prompt; add_line; __osc7_cwd; __wezterm_in_prompt=""'
else
    PROMPT_COMMAND='__reset_input_reporting; __reset_display_modes; set_prompt; add_line; __osc7_cwd'
fi

# git completion
if [ -e $HOME/.git-completion.bash ]
then
    source $HOME/.git-completion.bash
fi

if [ -e $HOME/.y/bin ]; then
    path_prepend "$HOME/.y/bin"
fi
if [ -e $HOME/.config/yarn/global/node_modules/.bin ]; then
    path_prepend "$HOME/.config/yarn/global/node_modules/.bin"
fi
# path_prepend "$HOME/.y/bin:$HOME/.config/yarn/global/node_modules/.bin"
# path_prepend "/usr/local/bin/git"



# nvim
alias nv='nvim'
alias gv='nvim'
alias vn='nvim'
# Scope NVIM_APPNAME to the single invocation. `export` leaked it into the rest
# of the shell session, so every later nvim (nv/gv/oa/oc/oj) silently picked up
# the last appname used.
alias nn='NVIM_APPNAME=nvim nvim'
alias nvc='nvim --clean'
alias nvi='NVIM_APPNAME=nvim-minimal nvim'
alias nvr='nvim -R'

if type npm &> /dev/null; then
    # env var instead of `npm config set` — invoking npm here costs
    # hundreds of ms on every shell startup
    export NPM_CONFIG_PREFIX="$HOME/.npm-global"
    path_prepend "$HOME/.npm-global/bin"
fi

# mkdir and change directory
mkcd(){
    mkdir -p $1 && cd $1 && pwd
}


# ruby env
if [ -e ~/.rbenv/shims ]; then
    path_prepend "/usr/local/bin"
    path_prepend "$HOME/.rbenv/shims"
    if which rbenv > /dev/null; then eval "$(rbenv init -)"; fi
fi

# rust env  for rust
if [[ -f $HOME/.cargo/env ]]; then
    source $HOME/.cargo/env
    # path_prepend "$HOME/.cargo/bin"
    # path_prepend "$HOME/.rustup/toolchains/nightly-aarch64-apple-darwin/bin"
fi

# pyenv env
if [ -e $HOME/.pyenv ]; then
    export PYENV_ROOT="$HOME/.pyenv"
    path_prepend "$PYENV_ROOT/bin"
fi

# clang for nvim, c++
# brew install llvm
if [ -d /usr/local/opt/llvm ]; then
    path_prepend "/usr/local/opt/llvm/bin"
fi
if [ -d /opt/homebrew/opt/llvm ]; then
    path_prepend "/opt/homebrew/opt/llvm/bin"
    export LDFLAGS="-L/opt/homebrew/opt/llvm/lib"
    export CPPFLAGS="-I/opt/homebrew/opt/llvm/include"
    export LLVM_SYMBOLIZER_PATH=/opt/homebrew/opt/llvm/bin/llvm-symbolizer
fi



## activate virtualenv
if [[ -n $VIRTUAL_ENV && -e "${VIRTUAL_ENV}/bin/activate" ]]; then
    source "${VIRTUAL_ENV}/bin/activate"
fi


## activate virtualenv
## suggest the function name below
function actvenv() {
    venv_path=$(find . -maxdepth 2 -type d -name "bin" -exec test -e '{}/activate' ';' -print -quit | sed 's/\/bin//g')
    if [ -z "$venv_path" ]; then
        echo "No Python virtual environment found in the current directory."
    else
        echo "Activating $venv_path"
        source "$venv_path/bin/activate"
    fi
}

# toggle virtualenv
function toggle_virtualenv(){
    if [[ "$VIRTUAL_ENV" != "" ]]; then
        echo "Deactivating virtual environment..."
        deactivate
    else
        venv_path=$(find . -maxdepth 2 -type d -name "bin" -exec test -e '{}/activate' ';' -print -quit | sed 's/\/bin//g')
        if [ -z "$venv_path" ]; then
            echo "No Python virtual environment found in the current directory."
        else
            echo "Activating $venv_path"
            source "$venv_path/bin/activate"
        fi
    fi
}

alias tv="toggle_virtualenv"




## rm alias
if type trash-put &> /dev/null
then
    alias rm=trash-put
fi

# pytest
alias pt='pytest -s'


# compile c++
cgpp(){
    g++ -std=gnu++17 -Wall -Wextra -O2 -o ./a.out $1
    echo '----------'
    ./a.out
}

# cd..
alias cd..="cd .."
# cd-
alias cd-="cd -"

# shutdown
alias shutdownnow="sudo shutdown -h +1"

# restart
alias restartnow="sudo shutdown -r +1"

# ssh / lpt (port-forward shorthand)
source "$HOME/dotfiles/.config/nix/home-manager/modules/configs/ssh.bash"

# rxsh (open a session on a Rex host and switch the Rex app to it)
source "$HOME/dotfiles/.config/nix/home-manager/modules/configs/rex.bash"

# z command
if type zoxide &> /dev/null; then
    eval "$(zoxide init bash)"
fi


# fzf activate key-bindings
if [ -e  ~/.nix-profile/share/fzf/key-bindings.bash ]; then
    source ~/.nix-profile/share/fzf/key-bindings.bash
fi

if type gh &> /dev/null; then
    eval "$(gh completion -s bash)"
fi

if [ -e ~/.openai ]; then
    export OPENAI_API_KEY=`cat ~/.openai`
fi

alias ruge="cargo generate --git https://github.com/mei28/rust-comp-template"

path_append "$HOME/.bin"

if [ -e "$HOME/.rye/env" ]; then
    source "$HOME/.rye/env"
    if command -v rye >/dev/null 2>&1; then
        eval "$(rye self completion -s bash 2>/dev/null)"
    fi
fi

if [ -e $HOME/.config/uv ]; then
    eval "$(uv generate-shell-completion bash)"
fi

if [ -e $HOME/go/bin ]; then
    path_prepend "$HOME/go/bin"
fi

# show completion
if [[ -t 1 ]]; then
    bind 'set show-all-if-ambiguous on'
fi

# tmux
if [[ ! -e ~/.tmux/plugins/tpm ]]; then
    git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi

function tmux() {
    if [ $# -eq 0 ]; then
        tmux attach -t default || tmux new -s default
    else
        command tmux "$@"
    fi
}


function kmux() {
    local name="${1:-default}"
    tmux kill-session -t "$name"
    echo "Killed tmux session: $name"
}
function dmux() {
    tmux detach-client
    echo "detach tmux client"
}

if type tmux &> /dev/null; then
    tcap() {
        if [ -z "$TMUX" ]; then
            echo "Error: Not in a tmux session" >&2
            return 1
        fi
        tmux capture-pane -p | nvim -R -
    }
fi

# herdr named sessions
if type herdr &> /dev/null; then
    # Refresh the sidebar ssh badge. Runs per pane shell so workspaces created
    # after the server started pick it up too; backgrounded to keep it off the
    # prompt's critical path.
    if [ "${HERDR_ENV:-}" = "1" ] && [ -x "$HOME/.config/herdr/bin/herdr-ssh-badge" ]; then
        "$HOME/.config/herdr/bin/herdr-ssh-badge" &>/dev/null &
        disown
    fi

    function herdr() {
        if [ $# -eq 0 ]; then
            command herdr --session main
        else
            command herdr "$@"
        fi
    }

    alias hdr='herdr'

    function nhdr() {
        local name="${1:-main}"
        herdr --session "$name"
    }

    function lhdr() {
        herdr session list
    }

    function dhdr() {
        local name="${1:-main}"
        if [ "$name" = "default" ]; then
            herdr session stop default && echo "Stopped herdr session: default"
        else
            herdr session stop "$name" &&
                herdr session delete "$name" &&
                echo "Deleted herdr session: $name"
        fi
    }

    function khdr() {
        dhdr "$@"
    }

    # Re-exec a login shell in every idle pane, then in this one, so long-lived
    # panes pick up dotfiles/nix changes without restarting the server. Panes
    # with a foreground program (agents, editors) are left alone. The calling
    # pane is skipped by id: during the loop its shell still owns the
    # foreground, so it would look idle and get a second exec typed into it.
    # __HM_SESS_VARS_SOURCED is dropped because hm-session-vars.sh returns early
    # while it is set, which would keep the old session variables.
    function _rhdr_respawn() {
        if [ "${HERDR_ENV:-}" != "1" ]; then
            echo "rhdr: run this inside a herdr pane" >&2
            return 1
        fi

        # $SHELL must expand in each target pane, not here.
        # shellcheck disable=SC2016
        local respawn='exec env -u __HM_SESS_VARS_SOURCED "$SHELL" -l'
        local list panes pane info idle
        list=$(herdr pane list) || return 1
        panes=$(jq -r '.result.panes[].pane_id' <<<"$list") || return 1
        for pane in $panes; do
            [ "$pane" = "$HERDR_PANE_ID" ] && continue
            info=$(herdr pane process-info --pane "$pane") || return 1
            idle=$(jq -r '.result.process_info | .shell_pid != null and .shell_pid == .foreground_process_group_id' <<<"$info") || return 1
            if [ "$idle" = "true" ]; then
                herdr pane run "$pane" "$respawn" || return 1
                echo "respawned: $pane"
            else
                echo "skipped (busy): $pane"
            fi
        done
        eval "$respawn"
    }

    # Stop a session and attach to it again, so its server restarts on the
    # installed herdr (a Nix install cannot live-handoff). Refused inside herdr:
    # stopping from a pane would also kill the shell running this.
    function _rhdr_restart() {
        local name="$1" answer
        if [ "${HERDR_ENV:-}" = "1" ]; then
            echo "rhdr: --restart must run outside herdr" >&2
            return 1
        fi

        read -r -n 1 -p "Stop herdr session '$name'? Every pane process exits. [y/N] " answer
        echo
        [[ "$answer" == [yY] ]] || return 0
        herdr session stop "$name" || return 1
        herdr --session "$name"
    }

    # rhdr                    re-exec idle pane shells (inside herdr)
    # rhdr --restart [name]   restart a session's server (outside herdr; default main)
    function rhdr() {
        if [ $# -eq 0 ]; then
            _rhdr_respawn
        elif [ "$1" = "--restart" ] && [ $# -le 2 ]; then
            _rhdr_restart "${2:-main}"
        else
            echo "usage: rhdr [--restart [name]]" >&2
            return 1
        fi
    }

    if type fzf &> /dev/null && type jq &> /dev/null; then
        function phdr() {
            local selection name
            selection=$(herdr session list --json | jq -r '.sessions[].name' | fzf --prompt="herdr session> " --print-query)
            name=$(printf '%s\n' "$selection" | tail -n 1)
            if [ -n "$name" ]; then
                herdr --session "$name"
            fi
        }
    fi
fi

source "$HOME/dotfiles/.config/nix/home-manager/modules/configs/completions/herdr.bash"
# ヒストリーの削除
export HISTCONTROL=ignoreboth

if [[ -e "$HOME/.modular" ]]; then
    export MODULAR_HOME="$HOME/.modular"
    path_prepend "$MODULAR_HOME/pkg/packages.modular.com_mojo/bin"
fi


# obsidian daily notes (ot / obm) — disabled in favour of org-mode.
# Uncomment to bring them back; the code lives in obsidian.bash.
# source "$HOME/dotfiles/.config/nix/home-manager/modules/configs/obsidian.bash"

# org-mode commands (org / oa / ow / om / oj / oi / oc / oh)
source "$HOME/dotfiles/.config/nix/home-manager/modules/configs/org.bash"

if command -v ngrok &>/dev/null; then
    eval "$(ngrok completion)"
fi


if type gitui &> /dev/null;
then
    alias gu='gitui'
fi

if type jj &> /dev/null;
then
    # fixed world-readable /tmp path is a symlink/clobber footgun; eval instead
    eval "$(jj util completion bash)"

    jjb() {
        if [ $# -eq 0 ]; then
            echo "Usage: jjb <branch>"
            return 1
        fi
        jj bookmark set -r @- "$1"
    }
fi


if type wezterm  &> /dev/null;
then
    alias imgcat='wezterm imgcat'
    eval "$(wezterm shell-completion --shell bash)"
fi


# sudo completion
complete -cf sudo
alias sudo='sudo '


# oj
if [[ -f ~/Documents/competitive-programing/scripts/oj_d.sh ]]; then
    source ~/Documents/competitive-programing/scripts/oj_d.sh
fi
if [[ -f ~/Documents/competitive-programing/scripts/oj_t.sh ]]; then
    source ~/Documents/competitive-programing/scripts/oj_t.sh
fi
if [[ -f ~/Documents/competitive-programing/scripts/oj_s.sh ]]; then
    source ~/Documents/competitive-programing/scripts/oj_s.sh
fi

# yazi
if type yazi &> /dev/null; then
    function yy() {
        local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
        yazi "$@" --cwd-file="$tmp"
        if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
            builtin cd -- "$cwd"
        fi
        rm -f -- "$tmp"
    }
fi

# https://x.com/walnuts1018/status/1839636079164715262?s=46&t=CQvD0ppkcFnFEeBoG47BZg
# alias "$"=""

case ${OSTYPE} in
    darwin*) export PNPM_HOME="$HOME/Library/pnpm" ;;
    linux*)  export PNPM_HOME="$HOME/.local/share/pnpm" ;;
esac
path_prepend "$PNPM_HOME"

if type pnpm &> /dev/null; then
    eval "$(pnpm completion bash)"
fi


# docker completion
if type docker &> /dev/null; then
    eval "$(docker completion bash)"
fi

# git graph serie
if type serie &> /dev/null; then
    alias gl='serie'
fi



# if [[ -f ~/.config/nix/completions/nix.bash ]]; then
#     source ~/.config/nix/completions/nix.bash
# fi

# cliperge
if type cliperge &> /dev/null; then
    alias cl='cliperge'
    alias cr='cliperge -r'
fi

# fzf-make
if type fzf-make &> /dev/null; then
    alias fm='fzf-make'
    alias fr='fzf-make repeat'
    alias fh='fzf-make history'
fi

# Prevent committing unresolved conflict markers
git() {
    if [[ "$1" == "commit" ]]; then
        local files_with_markers=()
        while IFS= read -r file; do
            if command git show ":$file" 2>/dev/null | grep -qE '^(<{7}|>{7}) '; then
                files_with_markers+=("$file")
            fi
        done < <(command git diff --cached --name-only --diff-filter=ACMR)

        if [[ ${#files_with_markers[@]} -gt 0 ]]; then
            echo "Error: Conflict markers detected. Commit aborted." >&2
            printf '  %s\n' "${files_with_markers[@]}" >&2
            return 1
        fi
    fi
    command git "$@"
}

# go to git root
alias gr='cd $(git rev-parse --show-toplevel)'

## git branch delete
alias gbd="git branch --merged | grep -vE '\\*\\|main' | xargs git branch -d"


## portsage
if type portsage &> /dev/null; then
    alias psa='portsage'
fi

## bun global packages
if type bun &> /dev/null; then
    path_prepend "$HOME/.bun/bin"
fi

if type bun &> /dev/null; then
    # @latest, like the status line, so both report the same ccusage version.
    # ccusage 20 dropped `blocks --live`; --active prints the current block once.
    alias ccu='bun x ccusage@latest'
    alias ccl='bun x ccusage@latest blocks --active'
fi

# エディタは無条件に設定する。
# 以前は `if type claude` の中にあったが、claude の入る ~/.local/bin が PATH に
# 加わるのは後方 (path_prepend "$HOME/.local/bin") なので判定時に見つからず、
# この export は一度も実行されていなかった。
#
# home-manager の sessionVariables でも同じ値を設定しているが、そちらは
# hm-session-vars.sh が __HM_SESS_VARS_SOURCED で二重読み込みを防ぐため、
# 古い値を持つ親から起動したシェルには届かない。bashrc 側はガードが無いので、
# 環境を引き継いだシェルでも上書きできる。
export EDITOR="nvim"
export VISUAL="nvim"

# Function to omit '%' for the fg command
fg() {
    # If there's an argument, run with '%', otherwise run as is
    if [ -n "$1" ]; then
        builtin fg %"$1"
    else
        builtin fg
    fi
}

# Do the same for the bg command
bg() {
    if [ -n "$1" ]; then
        builtin bg %"$1"
    else
        builtin bg
    fi
}

# A custom function to list jobs and resume one
jb() {
    # First, list the current jobs.
    # Using 'jobs -l' is clearer as it shows the process ID.
    jobs -l

    # If there are no jobs, exit the function here.
    if ! jobs &>/dev/null; then
        return
    fi

    # Prompt the user for input and wait.
    # The 'read' command stores the input in the 'job_num' variable.
    read -p "Enter job number to resume (or Enter to cancel): " job_num

    # Only run the fg command if a number was entered.
    if [[ -n "$job_num" ]]; then
        builtin fg %"$job_num"
    fi
}

jk() {
    # showing process IDs can help users identify which job they want to kill
    jobs -l

    # If there are no jobs, exit the function here.
    if ! jobs &>/dev/null; then
        return
    fi

    # promote user to enter the job number to kill
    read -p "Enter job number to kill (or Enter to cancel):" job_num

    # If a number was entered, run the kill command
    if [[ -n "$job_num" ]]; then
        kill %"$job_num"
    fi
}

# OSC52: terminal escape sequence to reach the LOCAL terminal's clipboard
_osc52_copy() {
    local data
    data=$(base64 | tr -d '\n')
    if [[ -n "$TMUX" ]]; then
        printf '\ePtmux;\e\e]52;c;%s\a\e\\' "$data"
    else
        printf '\e]52;c;%s\a' "$data"
    fi
}

# clipboard helper: reads from stdin and copies to clipboard
_copy_to_clipboard() {
    # Over ssh, target the local terminal's clipboard via OSC52, not the remote X.
    # Linux herdr panes inherit the herdr server's env, so SSH_* may be missing even
    # when viewed over ssh; herdr hands OSC52 to the client in use (ssh or desktop).
    if [[ -n "$SSH_TTY" || -n "$SSH_CONNECTION" ]] ||
        [[ -n "$HERDR_ENV" && "$OSTYPE" == linux* ]]; then
        _osc52_copy
        return
    fi
    if command -v pbcopy >/dev/null 2>&1; then
        pbcopy
    elif [[ -n "$WAYLAND_DISPLAY" ]] && command -v wl-copy >/dev/null 2>&1; then
        wl-copy
    elif [[ -n "$DISPLAY" ]] && command -v xclip >/dev/null 2>&1; then
        xclip -selection clipboard
    elif [[ -n "$DISPLAY" ]] && command -v xsel >/dev/null 2>&1; then
        xsel --clipboard --input
    else
        # GUI クリップボードツールが無い/使えない時は OSC52 にフォールバック
        _osc52_copy
    fi
}

# copy file content to clipboard
pbc() {
    if [ ! -f "$1" ]; then
        echo "Error: File '$1' does not exist."
        return 1
    fi
    if _copy_to_clipboard < "$1"; then
        echo "Copied $1!!"
    else
        echo "Error: failed to copy '$1' to clipboard."
        return 1
    fi
}

# copy pwd to clipboard; with an arg, copy that file/dir's absolute path instead
cpth() {
    if [ $# -eq 0 ]; then
        pwd | _copy_to_clipboard
        echo "Copied to clipboard: $(pwd)"
        return
    fi
    if [ ! -e "$1" ]; then
        echo "Error: '$1' does not exist." >&2
        return 1
    fi
    local abspath
    abspath="$(cd -- "$(dirname -- "$1")" >/dev/null && pwd)/$(basename -- "$1")"
    echo "$abspath" | _copy_to_clipboard
    echo "Copied to clipboard: $abspath"
}


# cmux: route dev-server browser opens to embedded browser
if [[ -n "$CMUX_SURFACE_ID" ]]; then
    export BROWSER="$HOME/.config/cmux/scripts/cmux-open-url.sh"
fi

# cmux: reset to a single fresh workspace at $HOME.
# Closes the calling workspace LAST — closing it kills this shell, so any
# workspace still queued after it in the loop would never get closed.
cmxfr() {
    if ! command -v cmux >/dev/null 2>&1; then
        echo "cmxfr: cmux CLI not found" >&2
        return 1
    fi
    if [[ -z "$CMUX_WORKSPACE_ID" ]]; then
        echo "cmxfr: run this inside a cmux terminal" >&2
        return 1
    fi
    local -x CMUX_QUIET=1   # silence alias-migration notices for child cmux calls
    local workspaces cur="$CMUX_WORKSPACE_ID"
    workspaces=$(cmux list-workspaces --id-format uuids 2>/dev/null | awk '{print $1}')
    if [[ -z "$workspaces" ]]; then
        echo "cmxfr: no workspaces found" >&2
        return 1
    fi
    cmux new-workspace --cwd "$HOME" --focus true 2>/dev/null
    sleep 0.3
    while IFS= read -r ws; do
        [[ "$ws" == "$cur" ]] && continue
        cmux close-workspace --workspace "$ws" 2>/dev/null
    done <<< "$workspaces"
    cmux close-workspace --workspace "$cur" 2>/dev/null
}

if [ -f ~/.bashrc.local ]; then
  . ~/.bashrc.local
fi

# .bashrc.linux でも追加していたため二重に入っていた。OS 共通のここに一本化する。
path_prepend "$HOME/.local/bin"

if type bonsai &> /dev/null; then
  eval "$(bonsai completion bash)"
  eval "$(bonsai shell-init bash)"
fi

if type ferment &> /dev/null; then
  eval "$(ferment completion bash)"
fi

if type opencode &> /dev/null; then
  alias opc='opencode'
fi

#=====================#
# change config by OS #
#=====================#

case ${OSTYPE} in
    darwin*)
        if [ -f ~/.config/nix/home-manager/modules/configs/.bashrc.darwin ]; then
            . ~/.config/nix/home-manager/modules/configs/.bashrc.darwin
        fi
        ;;
    linux*)
        if [ -f ~/.config/nix/home-manager/modules/configs/.bashrc.linux ]; then
            . ~/.config/nix/home-manager/modules/configs/.bashrc.linux
        fi
        ;;
esac

# Rex puts the server's `rex` first on PATH and in REX_BIN_DIR when it opens a terminal,
# but login and every PATH edit above, the OS files included, push it back or drop it.
# Put it in front again after all of them, as Rex's docs advise, so the hook and skill
# that `rex skill setup` installs for Claude Code and Codex find the `rex` that matches
# the server. Outside Rex the variable is unset. Earlier copies are removed first, since
# a nested shell runs this again after brew shellenv has reordered PATH.
if [ -n "$REX_BIN_DIR" ]; then
    _rex_path=":$PATH:"
    while [[ "$_rex_path" == *":$REX_BIN_DIR:"* ]]; do
        _rex_path="${_rex_path//":$REX_BIN_DIR:"/:}"
    done
    _rex_path="${_rex_path#:}"
    export PATH="$REX_BIN_DIR:${_rex_path%:}"
    unset _rex_path
fi

# Restore original working directory after init (see guard at top of file)
if [[ -d "$_bashrc_saved_pwd" ]]; then
    builtin cd "$_bashrc_saved_pwd"
fi
unset _bashrc_saved_pwd

#==========#
