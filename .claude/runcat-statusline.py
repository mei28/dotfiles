#!/usr/bin/env python3
"""
RunCat Neo — Claude Code statusLine sample.

Writes ~/.claude/runcat-usage.json shaped like:

    {
      "title": "Claude Code",
      "symbol": "staroflife",
      "metricsBarValue": "$1.23",
      "metrics": [
        {"title": "Model",   "formattedValue": "Opus 4.7"},
        {"title": "Context", "formattedValue": "67%", "normalizedValue": 0.67},
        {"title": "Today",   "formattedValue": "$1.23"},
        {"title": "Session", "formattedValue": "$0.23"},
        {"title": "5h",      "formattedValue": "3% · 2h13m",  "normalizedValue": 0.03},
        {"title": "7d",      "formattedValue": "3% · 4d6h",   "normalizedValue": 0.03}
      ],
      "lastUpdatedDate": "2026-06-07T05:55:36Z"
    }

Today's cost is computed locally from token usage (ccusage daily --offline --json)
priced at the Claude API tier each in-use model maps to. The model→tier mapping
mirrors the ANTHROPIC_DEFAULT_*_MODEL env vars that route Claude Code requests
to the internal GLM endpoint (glm-5.2-fp8→Opus, glm-5.2-nvfp4→Sonnet/Haiku), so
"what would this cost on Claude" stays consistent with what actually ran.
Session cost is read from the payload's cost.total_cost_usd directly.
"""

import json
import os
import re
import subprocess
import sys
import tempfile
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

OUT = Path(os.environ.get("RUNCAT_OUT_FILE", str(Path.home() / ".claude" / "runcat-usage.json")))
PRICE_CACHE = Path(os.environ.get("RUNCAT_PRICE_FILE", str(Path.home() / ".claude" / "runcat-prices.json")))
PRICING_URL = "https://platform.claude.com/docs/en/docs/build-with-claude/prompt-caching"
PRICE_TTL_SECONDS = 86400  # refresh once per day

# Tier in priority order. A proxy model backing several tiers (e.g. the same
# glm serving both Sonnet and Haiku) resolves to the first listed — the primary,
# heavier role, where the bulk of tokens actually run.
_TIER_PRIORITY = ["opus", "sonnet", "haiku", "fable"]
# Model name → tier keywords used to locate the right pricing-table row.
_TIER_KEYWORDS = {"opus": "opus", "sonnet": "sonnet", "haiku": "haiku", "fable": "fable"}


def _parse_price(cell):
    """'$6.25 / MTok' -> 6.25 (float). Raises ValueError on malformed input."""
    m = re.search(r"\$([0-9]+(?:\.[0-9]+)?)", cell)
    if not m:
        raise ValueError(f"unparseable price cell: {cell!r}")
    return float(m.group(1))


def _row_tier(model_cell):
    """Map a pricing-table 'Model' cell to a tier, skipping retired/unmatched rows."""
    low = model_cell.lower()
    if "retired" in low or "starting september" in low:
        return None
    for tier, kw in _TIER_KEYWORDS.items():
        if kw in low:
            return tier
    return None


def fetch_tiers():
    """Fetch Anthropic's prompt-caching pricing page and return {tier: {field: USD
    per MTok}}. Raises on fetch or parse failure — no fallback, so a broken page
    surfaces immediately rather than billing silently with stale numbers."""
    req = urllib.request.Request(PRICING_URL, headers={"User-Agent": "runcat-statusline/1.0"})
    html = urllib.request.urlopen(req, timeout=10).read().decode("utf-8", "replace")
    return parse_tiers(html)


# Pricing-table column header -> price field. Columns are located by header text,
# not position: the page once reordered them and every cell still parsed as a
# price, so positional reads mispriced output and cache tokens without an error.
_MODEL_HEADER = "Name"
_PRICE_HEADERS = {
    "Input": "input",
    "Output": "output",
    "5m writes": "cache_write_5m",
    "1h writes": "cache_write_1h",
    "Hits and refreshes": "cache_read",
}


def _cell_text(cell):
    return re.sub(r"<[^>]+>", "", cell).strip()


def parse_tiers(html):
    """Parse the pricing page HTML into {tier: {field: USD per MTok}}. Raises
    ValueError when no table carries every expected header or a tier is missing."""
    for table in re.findall(r"<table[^>]*>(.*?)</table>", html, re.DOTALL):
        rows = re.findall(r"<tr[^>]*>(.*?)</tr>", table, re.DOTALL)
        for i, row in enumerate(rows):
            header = [_cell_text(c) for c in re.findall(r"<th[^>]*>(.*?)</th>", row, re.DOTALL)]
            if all(h in header for h in [_MODEL_HEADER, *_PRICE_HEADERS]):
                return _parse_price_rows(rows[i + 1:], header)
    raise ValueError(f"pricing page has no table headed {[_MODEL_HEADER, *_PRICE_HEADERS]}")


def _parse_price_rows(rows, header):
    col = {h: header.index(h) for h in [_MODEL_HEADER, *_PRICE_HEADERS]}
    tiers = {}
    for row in rows:
        cells = [_cell_text(c) for c in re.findall(r"<td[^>]*>(.*?)</td>", row, re.DOTALL)]
        # A rowspan continuation (Haiku's over-100k-token prices) has no model
        # cell, so it is skipped and the model's first row sets its prices.
        if len(cells) != len(header):
            continue
        tier = _row_tier(cells[col[_MODEL_HEADER]])
        if tier is None or tier in tiers:
            continue
        tiers[tier] = {field: _parse_price(cells[col[h]]) for h, field in _PRICE_HEADERS.items()}
    missing = [t for t in _TIER_PRIORITY if t not in tiers]
    if missing:
        raise ValueError(f"pricing page missing tiers: {missing}")
    return tiers


def _cache_holds_every_price(cached_tiers):
    # Caches written before prices were keyed by field hold positional lists
    # (with the misread column order); they fail this check and are refetched.
    fields = set(_PRICE_HEADERS.values())
    return all(isinstance(cached_tiers.get(t), dict) and set(cached_tiers[t]) == fields for t in _TIER_PRIORITY)


def load_tiers():
    """Return {tier: {field: USD per MTok}}, refreshing the on-disk cache when it is
    older than PRICE_TTL_SECONDS or lacks a tier or price field."""
    if PRICE_CACHE.exists():
        cache = json.loads(PRICE_CACHE.read_text(encoding="utf-8"))
        age = datetime.now(timezone.utc).timestamp() - cache.get("fetchedAt", 0)
        if age < PRICE_TTL_SECONDS and _cache_holds_every_price(cache.get("tiers", {})):
            return {t: cache["tiers"][t] for t in _TIER_PRIORITY}
    tiers = fetch_tiers()
    payload = {"fetchedAt": int(datetime.now(timezone.utc).timestamp()), "tiers": {t: tiers[t] for t in _TIER_PRIORITY}}
    PRICE_CACHE.parent.mkdir(parents=True, exist_ok=True)
    PRICE_CACHE.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
    return tiers


# Map each proxy model to its Claude tier from the ANTHROPIC_DEFAULT_<TIER>_MODEL
# env vars that route Claude Code requests to it (e.g. ANTHROPIC_DEFAULT_OPUS_MODEL
# =glm-5.2-fp8 -> Opus). Built once at import; unknown models fall through to the
# claude-* prefix table for direct-Claude usage where env is unset.
_MODEL_TIER = {}
for _t in _TIER_PRIORITY:
    _m = os.environ.get(f"ANTHROPIC_DEFAULT_{_t.upper()}_MODEL")
    if _m and _m not in _MODEL_TIER:
        _MODEL_TIER[_m] = _t

# Fallback for direct-Claude usage (env unset): recognize real model ids by prefix.
_CLAUDE_PREFIX_TIER = [
    ("claude-opus", "opus"),
    ("claude-sonnet", "sonnet"),
    ("claude-haiku", "haiku"),
    ("claude-fable", "fable"),
]


def tier_for(model_name):
    tier = _MODEL_TIER.get(model_name)
    if tier:
        return tier
    for prefix, t in _CLAUDE_PREFIX_TIER:
        if model_name.startswith(prefix):
            return t
    return None


def time_left(resets_at):
    """Unix epoch seconds -> "3d4h" / "2h13m" / "47m" ("0m" once the window has passed)."""
    if not isinstance(resets_at, (int, float)):
        return None
    minutes = int((resets_at - datetime.now(timezone.utc).timestamp()) // 60)
    if minutes <= 0:
        return "0m"
    hours, minutes = divmod(minutes, 60)
    days, hours = divmod(hours, 24)
    if days:
        return f"{days}d{hours}h"
    if hours:
        return f"{hours}h{minutes:02d}m"
    return f"{minutes}m"


def pct(title, value, resets_at=None):
    if value is None:
        return None
    left = time_left(resets_at)
    formatted = f"{value:g}%" if left is None else f"{value:g}% · {left}"
    return {"title": title, "formattedValue": formatted, "normalizedValue": round(value / 100, 4)}


def today_cost_local():
    """Sum today's token usage priced at the Claude API tier each model maps to.

    Reads ccusage daily --offline --json (local logs only, ~0.8s) and prices
    tokens at the live Anthropic rates (cached 24h). Returns a USD float, or
    None when today's usage data is empty / ccusage is unavailable.
    Raises on a price-fetch/parse failure, or a ccusage row missing a token
    field, so the status line surfaces it rather than billing silently with
    wrong numbers.
    """
    tiers = load_tiers()
    try:
        out = subprocess.run(
            ["bun", "x", "ccusage@latest", "daily", "--offline", "--json"],
            capture_output=True, text=True, timeout=10, check=True,
        )
        daily = json.loads(out.stdout).get("daily", [])
    except (subprocess.SubprocessError, json.JSONDecodeError):
        return None
    return cost_for_day(daily, today_period(), tiers)


def today_period():
    """Today's local date as YYYY-MM-DD. ccusage groups daily rows by the system
    timezone, so a UTC date would select yesterday's row until UTC catches up."""
    return datetime.now(timezone.utc).astimezone().strftime("%Y-%m-%d")


def cost_for_day(daily, day, tiers):
    """Price the token counts of the ccusage daily row whose period is `day`."""
    total = 0.0
    for entry in daily:
        if entry.get("period") != day:
            continue
        for m in entry.get("modelBreakdowns", []):
            tier = tiers.get(tier_for(m.get("modelName", "")))
            if tier is None:
                continue
            # cacheCreationTokens counts both TTLs; the 1h share bills at a higher rate.
            write_1h = m["cacheCreation1hTokens"]
            write_5m = m["cacheCreationTokens"] - write_1h
            total += (
                m["inputTokens"] * tier["input"]
                + m["outputTokens"] * tier["output"]
                + write_5m * tier["cache_write_5m"]
                + write_1h * tier["cache_write_1h"]
                + m["cacheReadTokens"] * tier["cache_read"]
            ) / 1e6
    return total


def main():
    payload = json.load(sys.stdin)

    model = (payload.get("model") or {}).get("display_name") or "Claude Code"
    ctx = (payload.get("context_window") or {}).get("used_percentage")
    rate_limits = payload.get("rate_limits") or {}
    five_hour = rate_limits.get("five_hour") or {}
    seven_day = rate_limits.get("seven_day") or {}

    today_cost = None
    today_cost_err = None
    try:
        today_cost = today_cost_local()
    # Catch-all on purpose: any failure becomes an ERR value on the card. A narrower
    # catch would let an unexpected error kill the script, and the status line would
    # then keep showing the previous run's card with no sign that it is stale.
    except Exception as exc:  # noqa: BLE001
        today_cost_err = f"ERR:{type(exc).__name__}"
    session_cost = (payload.get("cost") or {}).get("total_cost_usd")

    snapshot = {
        "title": "Claude Code",
        "symbol": "staroflife",
        "metrics": [m for m in [
            {"title": "Model", "formattedValue": model},
            pct("Context", ctx),
            {"title": "Today", "formattedValue": today_cost_err or (f"${today_cost:.2f}" if today_cost is not None else None)} if (today_cost is not None or today_cost_err) else None,
            {"title": "Session", "formattedValue": f"${session_cost:.2f}"} if session_cost is not None else None,
            pct("5h", five_hour.get("used_percentage"), five_hour.get("resets_at")),
            pct("7d", seven_day.get("used_percentage"), seven_day.get("resets_at")),
        ] if m is not None],
        "lastUpdatedDate": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    }
    bar = today_cost_err or (f"${today_cost:.2f}" if today_cost is not None else None) or (f"{ctx:g}%" if ctx is not None else None)
    if bar is not None:
        snapshot["metricsBarValue"] = bar

    OUT.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=".runcat-", dir=str(OUT.parent))
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False)
    os.replace(tmp, OUT)

    print(model)


if __name__ == "__main__":
    main()
