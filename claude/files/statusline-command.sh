#!/bin/bash
# Approximation of the user's Powerlevel10k prompt (rainbow, ascii mode): flat dir + vcs blocks, no icons or separators.
input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
dir=${cwd/#"$HOME"/\~}
max=40
if [ ${#dir} -gt $max ]; then   # long path: keep the first folder and as many of the last ones as fit
  IFS=/ read -ra part <<<"$dir"
  start="${part[0]}/${part[1]}/..." end=${part[-1]}
  for ((i = ${#part[@]} - 2; i > 1; i--)); do
    longer="${part[i]}/$end"
    [ $((${#start} + 1 + ${#longer})) -le $max ] || break
    end=$longer
  done
  short="$start/$end"
  [ ${#short} -lt ${#dir} ] && dir=$short
fi
esc=$'\e'
out=""
seg() { # bg fg text
  out+="${esc}[48;5;$1m${esc}[38;5;$2m $3 "
}

seg 19 255 "$dir"            # dir

g() { git -C "$cwd" --no-optional-locks "$@"; }
top=$(g rev-parse --show-toplevel 2>/dev/null)
if [ -n "$top" ] && [ "$top" != "$HOME" ]; then # p10k disables vcs when workdir is ~
  branch=$(g symbolic-ref --short -q HEAD 2>/dev/null || g rev-parse --short HEAD 2>/dev/null)
  st=$(g status --porcelain 2>/dev/null)
  staged=$(printf '%s\n' "$st" | grep -c '^[MADRC]')
  unstaged=$(printf '%s\n' "$st" | grep -c '^.[MD]')
  untracked=$(printf '%s\n' "$st" | grep -c '^??')
  read -r behind ahead < <(g rev-list --left-right --count '@{u}...HEAD' 2>/dev/null)
  txt="on $branch"
  [ "${behind:-0}" -gt 0 ] && txt+=" <$behind"
  [ "${ahead:-0}" -gt 0 ] && txt+=" >$ahead"
  [ "$staged" -gt 0 ] && txt+=" +$staged"
  [ "$unstaged" -gt 0 ] && txt+=" !$unstaged"
  [ "$untracked" -gt 0 ] && txt+=" ?$untracked"
  bg=34; [ $((staged + unstaged)) -gt 0 ] && bg=3
  seg $bg 0 "$txt"
fi

model=$(echo "$input" | jq -r '.model.display_name // empty' 2>/dev/null)
[ -n "$model" ] && seg 5 235 "$model"

{ read -r pct; read -r used; read -r size; } < <(echo "$input" | jq -r '.context_window | (.used_percentage // ""), (.total_input_tokens // ""), (.context_window_size // "")' 2>/dev/null)
if [[ "$pct" =~ ^[0-9.]+$ ]]; then
  ctx=$(printf 'ctx %.0f%%' "$pct")
  [[ "$used" =~ ^[0-9]+$ && "$size" =~ ^[0-9]+$ ]] && ctx+=" $((used / 1000))k/$((size / 1000))k"
  seg 8 231 "$ctx"
fi

# Weekly (7-day) subscription limit; absent for API-key users and before the first response of a session.
{ read -r wpct; read -r wreset; } < <(echo "$input" | jq -r '.rate_limits.seven_day | (.used_percentage // ""), (.resets_at // "")' 2>/dev/null)
if [[ "$wpct" =~ ^[0-9.]+$ ]]; then
  wk=$(printf 'wk %.0f%%' "$wpct")
  [[ "$wreset" =~ ^[0-9]+$ ]] && wk+=" $(date -d "@$wreset" '+%a %H:%M')"
  wbg=2; (( ${wpct%.*} >= 50 )) && wbg=3; (( ${wpct%.*} >= 80 )) && wbg=1
  seg $wbg 0 "$wk"
fi

printf '%s' "$out${esc}[0m"
