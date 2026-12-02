#!/usr/bin/env bash

INPUT=$(cat)
PROJECT=$(echo "$INPUT" | jq -r '.cwd // "" | split("/") | last // ""')
BODY=$(echo "$INPUT" | jq -r '(.last_assistant_message // "応答が完了しました") | gsub("\\s+"; " ") | .[0:100]')
osascript \
  -e 'on run argv' \
  -e 'display notification (item 2 of argv) with title (item 1 of argv) sound name "Blow"' \
  -e 'end run' \
  "Claude Code: $PROJECT" "$BODY"
