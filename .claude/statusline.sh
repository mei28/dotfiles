#!/usr/bin/env bash

# 色定義
RED="\033[31m"
YELLOW="\033[33m"
GREEN="\033[32m"
RESET="\033[0m"

# Nerd Font icons (private-use area; printf to stay literal-byte safe)
ICN_DIR=$(printf '')      # folder
ICN_BRANCH=$(printf '')   # git branch

# 使用率に応じて色付きパーセントを返す (90%↑: 赤, 70%↑: 黄, それ以外: 緑)
colorize_pct() {
    local pct=$1
    local color=$GREEN
    [ "$pct" -ge 70 ] && color=$YELLOW
    [ "$pct" -ge 90 ] && color=$RED
    echo -e "${color}${pct}%${RESET}"
}

# Read JSON input from stdin
input=$(cat)

MODEL_DISPLAY=$(echo "$input" | jq -r '.model.display_name')
CURRENT_DIR=$(echo "$input" | jq -r '.workspace.current_dir')

# Git branch
GIT_BRANCH=""
if git rev-parse &>/dev/null; then
    BRANCH=$(git branch --show-current)
    if [ -n "$BRANCH" ]; then
        GIT_BRANCH=" | ${ICN_BRANCH} $BRANCH"
    else
        COMMIT_HASH=$(git rev-parse --short HEAD 2>/dev/null)
        if [ -n "$COMMIT_HASH" ]; then
            GIT_BRANCH=" | ${ICN_BRANCH} ($COMMIT_HASH)"
        fi
    fi
fi

# Shorten a token count for display: 1000000 -> 1M, 200000 -> 200k
format_tokens() {
    local n=$1
    if (( n % 1000000 == 0 )); then
        echo "$((n / 1000000))M"
    else
        echo "$((n / 1000))k"
    fi
}

# コンテキストウィンドウ使用率（分母の窓サイズも表示）
# Not used_percentage: it counts against the auto-compact window, which the
# payload does not carry, so its denominator could not be shown next to it.
ctx_tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens')
ctx_size=$(echo "$input" | jq -r '.context_window.context_window_size')
ctx_pct=$(( (ctx_tokens * 100 + ctx_size / 2) / ctx_size ))
CTX_DISPLAY="$(colorize_pct "$ctx_pct")/$(format_tokens "$ctx_size")"

# セッションコスト（JSON から直接取得）
session_cost=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
SESSION_COST=$(printf "$%.2f" "$session_cost")

# レートリミット（Pro/Max のみ、null の場合は非表示）
rate_5h=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')

# ccusage から残り時間を取得（today コストは ccusage の glm オフライン値が $0 に
# なるため使わず、下の runcat-statusline.py がローカル計算した値を JSON から読む）
full_status_line=$(echo "$input" | bun x ccusage@latest statusline "$@")
money_info=$(echo "$full_status_line" | cut -d '|' -f 2)
block_info_raw=$(echo "$money_info" | cut -d '/' -f 3 | xargs)
time_left=$(echo "$block_info_raw" | sed -n 's/.*(\(.*\)).*/\1/p')

# RunCat Neo custom metrics card. statusLine allows a single command, so the
# upstream sample is fed the same payload here. It diverges from upstream in
# pct()/time_left() (rate limit rows carry a reset countdown), the local
# today-cost calc (token usage priced at the Claude API tier each model maps to),
# and main(): the top level is wrapped so its functions import cleanly, and a
# payload that is not JSON fails instead of rendering an empty card. Re-syncing
# means re-applying those hunks.
# Its stdout (the model name) is dropped; the status line below is ours.
# Today's cost is the locally-calculated value written to the JSON card above.
RUNCAT_OUT="${RUNCAT_OUT_FILE:-$HOME/.claude/runcat-usage.json}"
# A failed run leaves the previous card in place; show ERR, not its stale cost.
if printf '%s' "$input" | "$HOME/dotfiles/.claude/runcat-statusline.py" >/dev/null; then
    today_cost=$(jq -r '.metricsBarValue // empty' "$RUNCAT_OUT" 2>/dev/null)
else
    today_cost="ERR"
fi
today_info="${today_cost} today"

RATE_DISPLAY=""
if [ -n "$rate_5h" ]; then
    r5=$(printf "%.0f" "$rate_5h")
    r5_fmt=$(colorize_pct "$r5")
    time_left_fmt=""
    [ -n "$time_left" ] && time_left_fmt="·${time_left}"

    RATE_DISPLAY=" | 5h ${r5_fmt}${time_left_fmt}"
fi

echo -e "󰚩 ${MODEL_DISPLAY} | ${ICN_DIR} ${CURRENT_DIR##*/}${GIT_BRANCH} | 󰍛 ctx: ${CTX_DISPLAY}\n󰃰 ${SESSION_COST} session / ${today_info}${RATE_DISPLAY}"
