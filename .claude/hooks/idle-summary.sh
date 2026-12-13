#!/usr/bin/env bash
set -euo pipefail

# idle-summary.sh — Hook for TeammateIdle event
#
# This hook runs when an agent team teammate is about to go idle.
# It checks that the teammate's last message contains a structured summary
# before allowing idle.
#
# Exit codes:
#   0 — Summary is present and well-formed, idle is allowed
#   2 — Summary is missing or incomplete, idle is blocked
#       (stderr is sent back to the teammate as feedback)
#
# Input: the TeammateIdle hook payload arrives as JSON on stdin. It carries
# `transcript_path` but not the teammate's message, so this script reads the
# teammate's last assistant message from that transcript (jq required).
# For manual testing, pass the message to check as the first argument.
# If the message cannot be read (no jq, no transcript, empty input), the hook
# fails open — same as quality-gate.sh when it detects no check command —
# because blocking every idle on unreadable input would trap the teammate.

# --- Required summary sections ---
REQUIRED_SECTIONS=("Findings" "Blockers" "Next Steps")

# --- Gather the message to check ---
input=""
if [[ -n "${1:-}" ]]; then
  input="$1"
elif [[ ! -t 0 ]]; then
  input=$(cat 2>/dev/null || echo "")
fi

message=""

if [[ -n "$input" && "$input" != \{* ]]; then
  # Not a hook payload: treat the input itself as the message.
  message="$input"
elif [[ -n "$input" ]] && command -v jq >/dev/null 2>&1; then
  transcript_path=$(echo "$input" | jq -r '.transcript_path // empty' 2>/dev/null || true)
  if [[ -n "$transcript_path" && -f "$transcript_path" ]]; then
    # Last assistant message text from the JSONL transcript.
    message=$(jq -rs '
      map(select(.type == "assistant"))
      | last
      | .message.content
      | if type == "array"
        then map(select(.type? == "text") | .text?) | join("\n")
        else (if type == "string" then . else "" end)
      end' "$transcript_path" 2>/dev/null || true)
  fi
fi

# --- Fail open when nothing could be read ---
if [[ -z "$message" ]]; then
  echo "Summary not checked: could not read the teammate's last message (needs jq and a transcript_path in the hook payload). Idle allowed."
  exit 0
fi

# --- Check for required sections ---
missing=()
for section in "${REQUIRED_SECTIONS[@]}"; do
  # Case-insensitive check for section headers (## Section, **Section**, Section:)
  if ! echo "$message" | grep -iqE "(^##\s*${section}|^\*\*${section}\*\*|^${section}\s*:)"; then
    missing+=("$section")
  fi
done

if [[ ${#missing[@]} -gt 0 ]]; then
  {
    echo "IDLE BLOCKED: Summary is incomplete."
    echo ""
    echo "Missing sections: ${missing[*]}"
    echo ""
    echo "Your summary must include these sections:"
    for section in "${REQUIRED_SECTIONS[@]}"; do
      echo "  - $section"
    done
    echo ""
    echo "Use markdown headers (## Section) or bold labels (**Section:**)."
  } >&2
  exit 2
fi

echo "Summary verified. Idle allowed."
exit 0
