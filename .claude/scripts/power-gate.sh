#!/usr/bin/env bash
# The power gate at the start of /prep and /go (PLAN.md §2.0, D-42).
#
#   power-gate.sh            exit 1 if the battery is under 25% and the Mac is not charging;
#                            otherwise keep the Mac awake with an Amphetamine session (started
#                            only if none is active) and exit 0
#   power-gate.sh --release  end the Amphetamine session, but only if this script started it
#
# A session that does not start (Amphetamine missing, automation refused) is reported and leaves
# no marker; one that does not end keeps its marker, so a later --release can try again.
set -u

min_percent=25
# Records that the gate started the session, so --release never ends one the owner started.
marker="${TMPDIR:-/tmp}/pronunciation-dict-power-gate.amphetamine"

amphetamine() {
  osascript -e "tell application \"Amphetamine\" to $1"
}

if [ "${1:-}" = "--release" ]; then
  if [ -f "$marker" ]; then
    if amphetamine "end session" >/dev/null; then
      rm -f "$marker"
      echo "Power gate: released (Amphetamine session ended)."
    else
      echo "Power gate: the Amphetamine session did not end; end it in Amphetamine."
      exit 1
    fi
  else
    echo "Power gate: released (Amphetamine session left as it was; the gate did not start it)."
  fi
  exit 0
fi

battery=$(pmset -g batt)
percent=$(printf '%s\n' "$battery" | grep -Eo '[0-9]+%' | head -n 1 | tr -d '%')

# AC power counts as charging, even when the battery is held ("AC attached; not charging").
# No percentage means a Mac without a battery.
if [ -n "$percent" ] && [ "$percent" -lt "$min_percent" ] &&
  printf '%s\n' "$battery" | grep -Eq "Battery Power|discharging"; then
  echo "Power gate: STOP. Battery at ${percent}% and not charging."
  exit 1
fi

if [ "$(amphetamine "session is active")" = "true" ]; then
  echo "Power gate: OK. Battery at ${percent:-n/a}%, Amphetamine session already active."
  exit 0
fi

# Duration 0 and interval 0 make an indefinite session, ended by --release.
if amphetamine "start new session with options {duration:0, interval:0, displaySleepAllowed:true}" >/dev/null; then
  touch "$marker"
  echo "Power gate: OK. Battery at ${percent:-n/a}%, Amphetamine session started."
else
  echo "Power gate: OK. Battery at ${percent:-n/a}%, but the Amphetamine session did not start, so the Mac may sleep."
fi
