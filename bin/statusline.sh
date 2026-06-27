#!/usr/bin/env bash
# Claude Code status line.
#   Left:  dir name + git branch / dirty markers
#   Right: context window %, then 5h / 7d rate-limit budgets (when present)
#
# Reads Claude Code's JSON status payload on stdin. Requires: bash, jq, git, awk, date.

input=$(cat)

# --- Left side ---
cwd=$(echo "$input" | jq -r '.workspace.current_dir')
dir_name=$(basename "$cwd")

git_info=""
if git -C "$cwd" rev-parse --git-dir > /dev/null 2>&1; then
  branch=$(git -C "$cwd" branch --show-current 2>/dev/null || echo "")
  if [ -n "$branch" ]; then
    status=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)
    status_info=""
    if [ -n "$status" ]; then
      modified=$(echo "$status" | grep -c '^ M\|^M ')
      untracked=$(echo "$status" | grep -c '^??')
      status_parts=""
      [ "$modified" -gt 0 ] && status_parts="${status_parts}*${modified}"
      [ "$untracked" -gt 0 ] && status_parts="${status_parts}+${untracked}"
      [ -n "$status_parts" ] && status_info="[$status_parts]"
    fi
    git_info=$(printf " on \033[1;35m \033[0m\033[1;35m%s\033[0m%s" "$branch" "$status_info")
  fi
fi

left=$(printf "\033[1;36m%s\033[0m%s" "$dir_name" "$git_info")

# --- Right side ---
compact_num() {
  n=$1
  if [ "$n" -ge 1000000 ]; then
    awk -v n="$n" 'BEGIN { v=n/1000000; if(v==int(v)){printf "%dM",v}else{printf "%.1fM",v} }'
  elif [ "$n" -ge 1000 ]; then
    awk -v n="$n" 'BEGIN { v=n/1000; if(v==int(v)){printf "%dk",v}else{printf "%.1fk",v} }'
  else
    echo "$n"
  fi
}

right=""

# Context window usage
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
if [ -n "$used_pct" ]; then
  used_int=$(printf '%.0f' "$used_pct")
  used_tokens=$(echo "$input" | jq -r 'if .context_window.used_percentage != null then (.context_window.used_percentage * .context_window.context_window_size / 100 + 0.5 | floor) else empty end')
  total_tokens=$(echo "$input" | jq -r '.context_window.context_window_size // empty')

  if [ "$used_int" -ge 80 ]; then
    ctx_color="\033[1;31m"
  elif [ "$used_int" -ge 50 ]; then
    ctx_color="\033[1;33m"
  else
    ctx_color="\033[1;32m"
  fi

  if [ -n "$used_tokens" ] && [ "$used_tokens" != "0" ] && [ -n "$total_tokens" ]; then
    used_fmt=$(compact_num "$used_tokens")
    total_fmt=$(compact_num "$total_tokens")
    ctx_str=$(printf "${ctx_color}ctx:%s%% (%s/%s)\033[0m" "$used_int" "$used_fmt" "$total_fmt")
  else
    ctx_str=$(printf "${ctx_color}ctx:%s%%\033[0m" "$used_int")
  fi
  right="$ctx_str"
fi

# Rate limits (Claude.ai subscription) — append if present.
# Helper: given a Unix epoch reset timestamp, return a human abbreviation
# of the time remaining, using the largest unit >= 1 (d / h / m).
fmt_reset() {
  local resets_at="$1"
  local now
  now=$(date +%s)
  local secs=$(( resets_at - now ))
  if [ "$secs" -le 0 ]; then
    echo "now"
    return
  fi
  if [ "$secs" -ge 86400 ]; then
    local days=$(( secs / 86400 ))
    local hrs=$(( (secs % 86400) / 3600 ))
    if [ "$hrs" -eq 0 ]; then
      echo "${days}d"
    else
      echo "${days}d ${hrs}h"
    fi
  elif [ "$secs" -ge 3600 ]; then
    local hrs=$(( secs / 3600 ))
    local mins=$(( (secs % 3600) / 60 ))
    if [ "$mins" -eq 0 ]; then
      echo "${hrs}h"
    else
      echo "${hrs}h ${mins}m"
    fi
  else
    local mins=$(( secs / 60 ))
    echo "${mins}m"
  fi
}

five_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
week_pct=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
week_reset=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')
rate_str=""
if [ -n "$five_pct" ]; then
  five_int=$(printf '%.0f' "$five_pct")
  if [ "$five_int" -ge 80 ]; then rate_color="\033[1;31m"
  elif [ "$five_int" -ge 50 ]; then rate_color="\033[1;33m"
  else rate_color="\033[0;37m"
  fi
  reset_label=""
  if [ -n "$five_reset" ] && [ "$five_reset" != "null" ]; then
    reset_label=" ($(fmt_reset "$five_reset"))"
  fi
  rate_str=$(printf " ${rate_color}5h:%s%%%s\033[0m" "$five_int" "$reset_label")
fi
if [ -n "$week_pct" ]; then
  week_int=$(printf '%.0f' "$week_pct")
  if [ "$week_int" -ge 80 ]; then wk_color="\033[1;31m"
  elif [ "$week_int" -ge 50 ]; then wk_color="\033[1;33m"
  else wk_color="\033[0;37m"
  fi
  reset_label=""
  if [ -n "$week_reset" ] && [ "$week_reset" != "null" ]; then
    reset_label=" ($(fmt_reset "$week_reset"))"
  fi
  rate_str="${rate_str}$(printf " ${wk_color}7d:%s%%%s\033[0m" "$week_int" "$reset_label")"
fi
[ -n "$rate_str" ] && right="${right}${rate_str}"

if [ -n "$right" ]; then
  printf "%s    %s" "$left" "$right"
else
  printf "%s" "$left"
fi
