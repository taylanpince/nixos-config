# The LG UltraFine 5K won't come up while the EC is allowed to charge from it. The EC charges from
# the strongest USB-C source, and the LG (94 W) beats the desk charger (86 W), so as soon as the
# LG's PD contract forms the EC switches its charge input to the LG's port. Charging over that rear
# USB4 port fails, the PD contract collapses, and the LG retries forever (2026-11-30 and 12-01).
# Blocking charging while the LG connects ("chargeoverride dontcharge") brings it up at once, and
# once its tiles are up the charger can be selected without disturbing it.
#
# This automates that: when a partner appears on the LG's port, block charging; once the LG's
# Thunderbolt device and both DP tiles are up, charge from the strongest other source. If no other
# charger is connected, charging stays blocked (the LG can't charge the laptop anyway) and switches
# over as soon as one is plugged in. When the LG goes away, the EC gets charge selection back.
# Watch it with: journalctl -u lg-charge-guard
# Manual equivalent: scripts/lg-charge-fix.sh
{ pkgs, ... }:

let
  # Rear-left USB4 port, the only one that runs the LG at 5K. Typec, UCSI and EC numbering match.
  lgPort = 3;
  guard = pkgs.writeShellApplication {
    name = "lg-charge-guard";
    runtimeInputs = [ pkgs.fw-ectool pkgs.coreutils ];
    text = ''
      lg_port=${toString lgPort}
      # How long to keep charging blocked for an LG that never comes up, before charging anyway.
      guard_timeout=120

      ec() {
        if timeout 10 ectool --interface=dev chargeoverride "$1" >/dev/null 2>&1; then
          echo "chargeoverride $1 ($2)"
        else
          echo "chargeoverride $1 FAILED ($2)"
        fi
      }

      lg_attached() { [ -d "/sys/class/typec/port$lg_port/port$lg_port-partner" ]; }

      # The LG's Thunderbolt router has enumerated and both DP tiles are connected.
      lg_up() {
        grep -qs 'UltraFine 5K' /sys/bus/thunderbolt/devices/*/device_name || return 1
        local n=0 s
        for s in /sys/class/drm/card*-DP-*/status; do
          [ "$(cat "$s" 2>/dev/null)" = connected ] && n=$((n + 1))
        done
        [ "$n" -ge 2 ]
      }

      # Print the EC port of the strongest online source other than the LG, if any (>= 9 V only,
      # so a bare 5 V supply doesn't count as a charger).
      best_charger() {
        local psy n port v c w best="" best_w=0
        for psy in /sys/class/power_supply/ucsi-source-psy-*; do
          [ "$(cat "$psy/online" 2>/dev/null)" = 1 ] || continue
          n=''${psy##*:}
          # UCSI connectors count from 1; EC/typec ports count from 0.
          port=$((10#$n - 1))
          [ "$port" = "$lg_port" ] && continue
          v=$(cat "$psy/voltage_now" 2>/dev/null) || continue
          c=$(cat "$psy/current_max" 2>/dev/null) || continue
          [ "$v" -ge 9000000 ] || continue
          w=$((v * c / 1000000000))   # µV × µA → mW
          if [ "$w" -gt "$best_w" ]; then best=$port best_w=$w; fi
        done
        [ -n "$best" ] && echo "$best"
      }

      # idle: no LG. guarding: LG attaching, charging blocked. blocked: LG up, no other charger.
      # charging: LG up, charging from $charger. gaveup: LG never came up; wait for it to detach.
      state=idle since=0 charger="" up_ticks=0

      use_charger() { # reason
        charger=$(best_charger) || charger=""
        if [ -n "$charger" ]; then
          ec "$charger" "$1"
          state=charging
        else
          [ "$state" = guarding ] || ec dontcharge "$1, no other charger"
          echo "no other charger connected; charging stays blocked until one is plugged in"
          state=blocked
        fi
      }

      while true; do
        now=$(date +%s)
        if ! lg_attached; then
          if [ "$state" != idle ]; then
            ec off "LG detached"
            state=idle charger=""
          fi
        else
          if lg_up; then up_ticks=$((up_ticks + 1)); else up_ticks=0; fi
          case $state in
            idle)
              if [ "$up_ticks" -gt 0 ]; then
                use_charger "LG already up"
              else
                ec dontcharge "LG attaching"
                state=guarding since=$now
              fi ;;
            guarding)
              # Wait for the tiles to hold for a few seconds before touching charging again.
              if [ "$up_ticks" -ge 3 ]; then
                use_charger "LG up after $((now - since))s"
              elif [ $((now - since)) -ge "$guard_timeout" ]; then
                echo "LG not up after ''${guard_timeout}s; giving up until it is replugged"
                if charger=$(best_charger); then ec "$charger" "guard timed out"; else ec off "guard timed out"; fi
                state=gaveup
              fi ;;
            blocked)
              if best_charger >/dev/null; then use_charger "charger plugged in"; fi ;;
            charging)
              # Unplugging the charger clears the override and the EC would pick the LG again.
              if ! [ "$(cat "/sys/class/power_supply/ucsi-source-psy-USBC000:00$((charger + 1))/online" 2>/dev/null)" = 1 ]; then
                use_charger "charger on port $charger gone"
              fi ;;
            gaveup) ;;
          esac
        fi
        sleep 1
      done
    '';
  };
in
{
  systemd.services.lg-charge-guard = {
    description = "Keep the EC from charging off the LG UltraFine 5K while it connects";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${guard}/bin/lg-charge-guard";
      Restart = "always";
      RestartSec = 5;
    };
  };
}
