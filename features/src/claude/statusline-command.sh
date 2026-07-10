#!/usr/bin/env bash
# Claude Code statusline script
# Outputs: git branch + dirty indicator | tokens used | context percentage

input=$(cat)

# --- Git info ---
cwd=$(echo "$input" | jq -r '.cwd // .workspace.current_dir // empty')
git_part=""
if [ -n "$cwd" ]; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    dirty=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)
    if [ -n "$dirty" ]; then
      git_part="$branch*"
    else
      git_part="$branch"
    fi
  fi
fi

model_part=$(echo "$input" | jq -r '.model.display_name // "N/A"')

# --- Context info ---
used_tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
ctx_size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

ctx_part=""
if [ -n "$used_tokens" ] && [ -n "$ctx_size" ]; then
  if [ -n "$used_pct" ]; then
    ctx_part="ctx: $(printf '%.0f' "$used_pct")% (${used_tokens}/${ctx_size})"
  else
    ctx_part="ctx:${used_tokens}/${ctx_size}"
  fi
fi

# --- Usage ---
five_hour_usage=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_hour_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
weekly_usage=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')

# Format the time remaining until a reset timestamp (ISO 8601 or epoch) as "Xh YYm"
fmt_remaining() {
  local target="$1" now target_epoch diff h m
  now=$(date +%s)
  if [[ "$target" =~ ^[0-9]+$ ]]; then
    target_epoch="$target"
    # Normalize millisecond epochs to seconds
    [ "${#target}" -ge 13 ] && target_epoch=$(( target / 1000 ))
  else
    target_epoch=$(date -d "$target" +%s 2>/dev/null)
  fi
  [ -z "$target_epoch" ] && return
  diff=$(( target_epoch - now ))
  [ "$diff" -lt 0 ] && diff=0
  h=$(( diff / 3600 ))
  m=$(( (diff % 3600) / 60 ))
  printf '%dh%02dm' "$h" "$m"
}

usg_part=""
if [ -n "$five_hour_usage" ]; then
  usg_part="5h: $(printf '%.0f' "$five_hour_usage")%"
  if [ -n "$five_hour_reset" ]; then
    remaining=$(fmt_remaining "$five_hour_reset")
    [ -n "$remaining" ] && usg_part="$usg_part <$remaining>"
  fi
fi
[ -n "$weekly_usage" ] && usg_part="${usg_part:+$usg_part }7d: $(printf '%.0f' "$weekly_usage")%"

# --- Assemble output ---
parts=()
[ -n "$model_part" ] && parts+=("$model_part")
[ -n "$git_part" ] && parts+=("$git_part")
[ -n "$ctx_part" ] && parts+=("$ctx_part")
[ -n "$usg_part" ] && parts+=("$usg_part")

sep=" · "
output=""
for part in "${parts[@]}"; do
  output="${output:+$output$sep}$part"
done
printf '%s' "$output"