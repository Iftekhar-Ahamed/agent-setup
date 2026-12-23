#!/bin/bash
# Docker microVM: feed Docker's silent status command, then print the real status line.
input=$(cat)
printf '%s' "$input" | /usr/local/bin/sbx-claude-hook claude-status
printf '%s' "$input" | bash ~/.claude/statusline-command.sh
# While a plannotator page is open, add a clickable label. microvm.sh publishes this port to the PC.
if (exec 3<>/dev/tcp/127.0.0.1/19432) 2>/dev/null; then
  printf '\e]8;;http://localhost:19432\e\\\e[48;5;25;38;5;255m Annotate \e[0m\e]8;;\e\\'
fi
