#!/usr/bin/env bash
# Make the laptop charge from the real charger while the LG UltraFine 5K is connected,
# and log every use so you can see how often it is needed.
#
# When the LG's 94 W PD contract comes up, the EC picks it as the charge port (it
# offers more than the charger), but charging over the rear USB4 port fails and the
# EC never falls back. The battery drains with ACAD=0 and two sources online. Forcing
# the charge port to the charger fixes it; the override clears when that port is
# unplugged or the EC resets, so it has to be re-applied per connect.
#
# nixos/modules/lg-charge-guard.nix now does this automatically on every LG connect; this is
# the manual fallback.
#
# EC port numbers match /sys/class/typec/portN (charger usually 0, LG 3); `status`
# lists the online sources if the charger is somewhere else.
#
# Usage:
#   lg-charge-fix.sh [PORT]   Charge from PORT (default 0) via the EC override (sudo)
#   lg-charge-fix.sh off      Hand charge-port selection back to the EC (sudo)
#   lg-charge-fix.sh status   Show AC/battery state and the online USB-C sources
#   lg-charge-fix.sh --log    Print the log
#   lg-charge-fix.sh --count  Summarise how often it has been used
set -u

log="${XDG_STATE_HOME:-$HOME/.local/state}/lg-charge-fix.log"
mkdir -p "$(dirname "$log")"
bat=/sys/class/power_supply/BAT1

power_state() {
  printf 'AC=%s battery=%s %s%%' "$(cat /sys/class/power_supply/ACAD/online)" \
    "$(cat $bat/status)" "$(cat $bat/capacity)"
}

show_status() {
  echo "$(power_state)"
  local psy n
  for psy in /sys/class/power_supply/ucsi-source-psy-*; do
    [ "$(cat "$psy/online")" = 1 ] || continue
    n=${psy##*:}
    # UCSI connectors count from 1; EC/typec ports count from 0.
    printf '  port %d: %d V / %s A\n' "$((10#$n - 1))" "$(($(cat "$psy/voltage_now") / 1000000))" \
      "$(awk '{ printf "%.1f", $1 / 1000000 }' "$psy/current_max")"
  done
}

case "${1:-}" in
  status)
    show_status
    exit 0 ;;
  --log)
    [ -f "$log" ] && cat "$log" || echo "No log yet at $log"
    exit 0 ;;
  --count)
    if [ -f "$log" ]; then
      printf 'Overrides logged: %s\n' "$(grep -c $'\toverride\t' "$log")"
      printf 'By day (most recent last):\n'
      grep $'\toverride\t' "$log" | cut -f1 | cut -d' ' -f1 | uniq -c | tail -14
    else
      echo "No log yet at $log"
    fi
    exit 0 ;;
esac

target=${1:-0}
if [ "$target" != off ] && ! [[ "$target" =~ ^[0-3]$ ]]; then
  echo "Port must be 0-3 or 'off'." >&2
  exit 1
fi

# Build ectool from the flake's pinned nixpkgs (cached after the first run).
ectool=$(nix build --no-link --print-out-paths --inputs-from "$HOME/config/nixos" nixpkgs#fw-ectool)/bin/ectool
if [ ! -x "$ectool" ]; then
  echo "Could not build fw-ectool." >&2
  exit 1
fi

ts=$(date '+%Y-%m-%d %H:%M:%S')
before=$(power_state)
if ! sudo "$ectool" --interface=dev chargeoverride "$target"; then
  printf '%s\tfailed\t%s\t%s\n' "$ts" "$target" "$before" >> "$log"
  echo "ectool chargeoverride $target failed. (logged)" >&2
  exit 1
fi
# Give the EC a moment to switch inputs before reading the result.
sleep 3
after=$(power_state)

kind=override
[ "$target" = off ] && kind=restore
printf '%s\t%s\t%s\tbefore: %s\tafter: %s\n' "$ts" "$kind" "$target" "$before" "$after" >> "$log"
echo "before: $before"
echo "after:  $after"
[ "$target" != off ] && [ "${after#AC=1}" = "$after" ] &&
  echo "Still no AC; check '$(basename "$0") status' for the charger's port."
echo "(logged to $log)"
