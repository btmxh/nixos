# Turns the external monitor's output off while the phone is away from home.
# OUTPUT and AWAY_MINUTES come from the Nix module.
state="${XDG_STATE_HOME:-$HOME/.local/state}/extmon"
mkdir -p "$state"

get() { cat "$state/$1" 2>/dev/null || true; }
put() { printf '%s\n' "$2" >"$state/$1"; }

# Found here rather than inherited, so the command also works over SSH.
niri_msg() {
  local socket
  # shellcheck disable=SC2012 # niri picks the names, nothing odd in them
  socket=$(ls -t "/run/user/$(id -u)"/niri.*.sock 2>/dev/null | head -n1)
  [ -n "$socket" ] && NIRI_SOCKET=$socket niri msg "$@"
}

# on, off, or unplugged
output_state() {
  niri_msg --json outputs 2>/dev/null | jq -r --arg o "$OUTPUT" \
    'if has($o) | not then "unplugged" elif .[$o].logical then "on" else "off" end' ||
    echo unplugged
}

set_output() {
  case "$(output_state)" in
  unplugged | "$1") ;;
  *) niri_msg output "$OUTPUT" "$1" >/dev/null && echo "$OUTPUT $1" ;;
  esac
}

# DMS blanks every screen after its idle timeout, so a blanked output means
# nobody is using the machine.
is_idle() { [ "$(cat /sys/class/drm/card*-"$OUTPUT"/dpms 2>/dev/null)" = Off ]; }

# MAC of an address that answers right now. A sleeping phone may ignore pings
# but still answers the ARP request that precedes them.
mac_of() {
  ping -c1 -W2 "$1" >/dev/null 2>&1 || sleep 6
  ip -4 neigh show "$1" nud reachable | sed -n 's/.*lladdr \([0-9a-f:]*\).*/\1/p' | head -n1
}

gateway_mac() {
  local gw
  gw=$(ip -4 route show default | sed -n 's/.*via \([0-9.]*\).*/\1/p' | head -n1)
  [ -z "$gw" ] || mac_of "$gw"
}

find_phone() {
  local mac ip prefix i
  mac=$(get phone)
  ip=$(get phone-ip)
  [ -n "$ip" ] && [ "$(mac_of "$ip")" = "$mac" ] && return 0

  # The address may have changed: ask the whole /24.
  prefix=$(ip -4 route show default | sed -n 's/.*via \([0-9]*\.[0-9]*\.[0-9]*\)\..*/\1/p' | head -n1)
  [ -n "$prefix" ] || return 1
  for i in $(seq 1 254); do ping -c1 -W2 "$prefix.$i" >/dev/null 2>&1 & done
  wait
  sleep 6
  ip=$(ip -4 neigh show nud reachable | grep -F "lladdr $mac" | cut -d' ' -f1 | head -n1)
  [ -n "$ip" ] && put phone-ip "$ip"
}

# One round. `away` holds the time the phone was last seen leaving, `parked`
# exists while this script is the one keeping the output off.
tick() {
  case "$(get mode)" in
  on | off)
    set_output "$(get mode)"
    return
    ;;
  esac

  # Without a phone, or on another network, there is nothing to conclude.
  [ -n "$(get phone)" ] || return 0
  [ "$(gateway_mac)" = "$(get home)" ] || return 0

  if find_phone; then
    rm -f "$state/away"
    if [ -e "$state/parked" ]; then
      set_output on
      rm -f "$state/parked"
    fi
    return
  fi

  [ -e "$state/away" ] || put away "$(date +%s)"
  if [ ! -e "$state/parked" ]; then
    [ $(($(date +%s) - $(get away))) -ge $((AWAY_MINUTES * 60)) ] || return 0
    is_idle || return 0
    touch "$state/parked"
  fi
  # Repeated every round because a niri config reload turns the output back on.
  set_output off
}

case "${1:-status}" in
on | off)
  put mode "$1"
  rm -f "$state/parked"
  set_output "$1"
  ;;
auto)
  # An output left off is treated as parked, so coming home turns it back on.
  put mode auto
  if [ "$(output_state)" = off ]; then touch "$state/parked"; fi
  ;;
phone)
  mac=$(printf '%s' "${2:-}" | tr 'A-F-' 'a-f:')
  if [[ ! $mac =~ ^([0-9a-f]{2}:){5}[0-9a-f]{2}$ ]]; then
    echo "usage: extmon phone <Wi-Fi MAC address>, while at home" >&2
    exit 1
  fi
  home=$(gateway_mac)
  if [ -z "$home" ]; then
    echo "the router does not answer, try again on the home Wi-Fi" >&2
    exit 1
  fi
  put home "$home"
  put phone "$mac"
  rm -f "$state/phone-ip" "$state/away"
  if find_phone; then echo "found the phone at $(get phone-ip)"; else echo "saved, but the phone does not answer right now"; fi
  ;;
status)
  mode=$(get mode)
  echo "mode:   ${mode:-auto}"
  echo "output: $OUTPUT $(output_state)"
  if [ -z "$(get phone)" ]; then
    echo "phone:  not set, see: extmon phone <MAC>"
  elif [ -e "$state/away" ]; then
    echo "phone:  away since $(date -d "@$(get away)" '+%F %H:%M')"
  else
    echo "phone:  home"
  fi
  ;;
watch)
  while true; do
    tick || true
    sleep 60
  done
  ;;
tick) tick ;;
*)
  echo "usage: extmon [status|auto|on|off|phone <MAC>]" >&2
  exit 1
  ;;
esac
