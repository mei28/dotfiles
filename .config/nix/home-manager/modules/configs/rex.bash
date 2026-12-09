# Rex helpers. Sourced from .bashrc.
# rxsh opens a session on a Rex host and switches the Mac app to it.

function rxsh() {
    if [[ $OSTYPE != darwin* || -z $REX_BLOCK ]]; then
        echo "rxsh: run this from a Rex pane on the Mac" >&2
        return 1
    fi
    local cmd
    for cmd in rex jq fzf; do
        if ! command -v "$cmd" >/dev/null; then
            echo "rxsh: $cmd not found" >&2
            return 1
        fi
    done

    local host="" name=""
    while (($#)); do
        case $1 in
        -s | --session)
            if [[ -z ${2-} ]]; then
                __rxsh_usage
                return 1
            fi
            name=$2
            shift
            ;;
        -*)
            __rxsh_usage
            return 1
            ;;
        *)
            if [[ -n $host ]]; then
                __rxsh_usage
                return 1
            fi
            host=$1
            ;;
        esac
        shift
    done

    local out
    out=$(__rxsh_host_labels) || return 1
    local -a labels
    mapfile -t labels < <(printf '%s' "$out")
    if ((${#labels[@]} == 0)); then
        echo "rxsh: rex hosts lists no host; add one in the Rex app with Add Remote Host…" >&2
        return 1
    fi
    # client.host.switch takes no target host, so the app can only be sent to
    # the right host when there is just one. rex hosts stands in for the hosts
    # the app is connected to.
    if ((${#labels[@]} > 1)); then
        echo "rxsh: rex hosts lists ${#labels[@]} hosts and rxsh can only switch to one; open the session from the Rex sidebar" >&2
        return 1
    fi
    host=$(__rxsh_choose_host "$host" "${labels[@]}") || return 1

    out=$(__rxsh_app_clients "" client ls -s "$REX_BLOCK") || return 1
    local -a local_apps
    mapfile -t local_apps < <(printf '%s' "$out")
    if ((${#local_apps[@]} == 0)); then
        echo "rxsh: no Rex app is connected to this server" >&2
        return 1
    fi
    if ((${#local_apps[@]} > 1)); then
        echo "rxsh: ${#local_apps[@]} Rex apps are connected to this server; rxsh needs one" >&2
        return 1
    fi
    local local_app local_label
    IFS=$'\t' read -r local_app local_label <<<"${local_apps[0]}"
    if [[ -z $local_label ]]; then
        echo "rxsh: the Rex app has no label, so rxsh cannot find its client on $host" >&2
        return 1
    fi

    # The app connects to each server as a separate client. On 1.0.1-preview.2
    # both clients carry the app's label, so the label finds the host's one.
    out=$(__rxsh_app_clients "$local_label" -S "$host" client ls) || return 1
    local -a host_apps
    mapfile -t host_apps < <(printf '%s' "$out")
    if ((${#host_apps[@]} == 0)); then
        echo "rxsh: the Rex app is not connected to $host; open $host in the Rex app first" >&2
        return 1
    fi
    if ((${#host_apps[@]} > 1)); then
        echo "rxsh: ${#host_apps[@]} Rex apps labelled $local_label are connected to $host; rxsh cannot tell which is this one" >&2
        return 1
    fi
    local host_app
    IFS=$'\t' read -r host_app _ <<<"${host_apps[0]}"

    local label=$host
    if [[ -n $name ]]; then
        label="$host/$name"
    fi
    local id
    id=$(__rxsh_session_id "$host" "$label") || return 1

    # session.select only finds sessions on the server the app window shows,
    # so move the window to the host first.
    rex -C "$local_app" "do" client.host.switch || return 1
    rex -S "$host" -C "$host_app" "do" session.select "session_id=$id"
}

# Prints the ID of the session on HOST labelled LABEL.
function __rxsh_session_id() {
    local host=$1 label=$2 json out
    json=$(rex -S "$host" session ls --json) || return 1
    out=$(jq -r --arg label "$label" '.sessions[] | select(.label == $label) | .session_id' <<<"$json") || return 1
    local -a ids
    mapfile -t ids < <(printf '%s' "$out")
    if ((${#ids[@]} > 1)); then
        echo "rxsh: $host has ${#ids[@]} sessions labelled $label; rename or close all but one" >&2
        return 1
    fi
    if ((${#ids[@]} == 1)); then
        echo "${ids[0]}"
        return 0
    fi
    json=$(rex -S "$host" new "$label" --json) || return 1
    if ! jq -er '.session_id' <<<"$json"; then
        echo "rxsh: rex new returned no session id: $json" >&2
        return 1
    fi
}

# Prints "<id>\t<label>" for each connected Rex app client labelled LABEL, or
# for every one when LABEL is empty. The arguments after LABEL are the rex
# command that lists the clients, without --json.
function __rxsh_app_clients() {
    local label=$1 json
    shift
    json=$(rex "$@" --json) || return 1
    jq -r --arg label "$label" '.clients[]
        | select(.info.kind == "app" and .connection_state == "connected")
        | select($label == "" or .info.label == $label)
        | [.client_id, .info.label] | @tsv' <<<"$json"
}

# Prints HOST when it is one of the LABELS that follow it. With an empty HOST,
# prints the label picked in fzf.
function __rxsh_choose_host() {
    local host=$1 label
    shift
    if [[ -z $host ]]; then
        if ! printf '%s\n' "$@" | fzf --prompt="rex host> "; then
            echo "rxsh: no host chosen" >&2
            return 1
        fi
        return 0
    fi
    for label in "$@"; do
        if [[ $label == "$host" ]]; then
            echo "$host"
            return 0
        fi
    done
    echo "rxsh: $host is not in rex hosts" >&2
    return 1
}

# Prints the label of each host in `rex hosts`, one per line.
function __rxsh_host_labels() {
    local json
    json=$(rex hosts list --json) || return 1
    jq -r '.hosts[].host.label' <<<"$json"
}

function __rxsh_usage() {
    echo "usage: rxsh [<host>] [-s|--session <name>]" >&2
}

function __rxsh_complete() {
    local cur=${COMP_WORDS[COMP_CWORD]} labels i
    # Only the host is completed, and only while no host has been typed.
    case ${COMP_WORDS[COMP_CWORD - 1]} in
    -s | --session) return 0 ;;
    esac
    for ((i = 1; i < COMP_CWORD; i++)); do
        case ${COMP_WORDS[i]} in
        -s | --session) ((i++)) ;;
        *) return 0 ;;
        esac
    done
    # rex's errors would be printed over the line being typed, so completion
    # drops them; running rxsh shows them.
    labels=$(__rxsh_host_labels 2>/dev/null) || return 1
    mapfile -t COMPREPLY < <(compgen -W "$labels" -- "$cur")
}
complete -F __rxsh_complete rxsh
