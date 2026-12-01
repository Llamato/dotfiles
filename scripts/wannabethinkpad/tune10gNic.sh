#!/run/current-system/sw/bin/bash
# Tune the Realtek RTL8159 USB 10GbE NIC (enu1) on wannabethinkpad (M1 Max / Asahi).
#
# The link trains to 10000baseT/Full, but all xHCI/r8152 IRQ + NAPI softirq work
# lands on the two efficiency cores (cpu0/cpu1, capacity 485) while the eight
# P-cores (capacity 1024) idle. That caps iperf3 at ~5 Gbit/s.
#
#   sudo ./tune10gNic.sh                 # IRQ -> P-cores, MTU 9000, threaded NAPI
#   sudo ./tune10gNic.sh --test 10.20.30.3   # same, plus iperf3 before/after
#   sudo ./tune10gNic.sh --revert        # undo everything (runtime state only)
#   ./tune10gNic.sh --dry-run            # show what would happen, no root needed
#
# All changes are runtime-only; they do not survive a reboot. To make them
# permanent, put them in the NixOS config.
#
# Hard ceiling to keep in mind: the RTL8159 is a USB 3.2 Gen 2x2 (20 Gbps) chip,
# the M1 Max controller is single-lane SuperSpeed+ (Gen 2x1, ~9.5 Gbit/s payload).
# Expect ~6.5-8 Gbit/s after tuning, never true 10GbE line rate.

set -euo pipefail

IFACE="enu1"
MTU=9000
DO_MTU=1
DO_TEST=0
TEST_PEER="10.20.30.2"
TEST_SECS=8
DRY=0
REVERT=0

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -i|--iface)   IFACE="$2"; shift 2 ;;
    -m|--mtu)     MTU="$2"; shift 2 ;;
    --no-mtu)     DO_MTU=0; shift ;;
    -t|--test)    DO_TEST=1; shift ;;
    -p|--peer)    TEST_PEER="$2"; DO_TEST=1; shift 2 ;;
    --revert)     REVERT=1; shift ;;
    -n|--dry-run) DRY=1; shift ;;
    -h|--help)    usage 0 ;;
    *) echo "unknown option: $1" >&2; usage 1 ;;
  esac
done

if [[ ! -d "/sys/class/net/$IFACE" ]]; then
  echo "interface $IFACE does not exist (available: $(ls /sys/class/net | tr '\n' ' '))" >&2
  exit 1
fi

if [[ $DRY -eq 0 && $EUID -ne 0 ]]; then
  echo "not root - rerun as: sudo $0 $*" >&2
  exit 1
fi

run() {
  if [[ $DRY -eq 1 ]]; then
    echo "  would run: $*"
  else
    "$@"
  fi
}

write_to() {   # write_to <file> <value>
  local file="$1" value="$2"
  if [[ ! -e "$file" ]]; then
    echo "  skip: $file does not exist"
    return 0
  fi
  if [[ $DRY -eq 1 ]]; then
    echo "  would write: $value -> $file"
  elif printf '%s' "$value" > "$file" 2>/dev/null; then
    echo "  ok: $file = $value"
  else
    echo "  FAILED: writing $value to $file" >&2
  fi
}

# ---- P-core discovery (Asahi/Apple silicon: capacity 1024 = P-core, 485 = E-core)
pcore_list() {
  local max=0 cap list="" c f
  for f in /sys/devices/system/cpu/cpu*/cpu_capacity; do
    [[ -r "$f" ]] || continue
    cap=$(cat "$f")
    if (( cap > max )); then max=$cap; fi
  done
  for f in /sys/devices/system/cpu/cpu*/cpu_capacity; do
    [[ -r "$f" ]] || continue
    cap=$(cat "$f")
    if (( cap != max )); then continue; fi
    c=$(basename "$(dirname "$f")"); c=${c#cpu}
    list+="$c,"
  done
  printf '%s' "${list%,}"
}

# ---- xHCI interrupt numbers (the bus the USB NIC hangs off)
nic_irqs() {
  local line irq out=""
  while read -r line; do
    irq=${line%%:*}; irq=${irq// /}
    out+="$irq "
  done < <(grep -i 'xhci-hcd' /proc/interrupts || true)
  printf '%s\n' "$out"
}

show_state() {
  echo "--- state -----------------------------------------------------------"
  echo "  link speed : $(cat "/sys/class/net/$IFACE/speed" 2>/dev/null || echo 'n/a') Mbit/s"
  echo "  mtu        : $(cat "/sys/class/net/$IFACE/mtu")"
  echo "  threaded   : $(cat "/sys/class/net/$IFACE/threaded" 2>/dev/null || echo 'n/a')"
  for irq in $(nic_irqs); do
    echo "  irq $irq affinity: $(cat "/proc/irq/$irq/smp_affinity_list" 2>/dev/null)"
  done
  echo "  ethtool    : $(ethtool "$IFACE" 2>/dev/null | awk -F': ' '/^\tSpeed/{print $2}')"
}

iperf_run() {
  local dir="$1"
  echo "--- iperf3 $dir -> $TEST_PEER (${TEST_SECS}s) ------------------------------"
  if [[ $DRY -eq 1 ]]; then
    echo "  (dry run: skipped)"
    return 0
  fi
  if [[ $dir == "rx" ]]; then
    iperf3 -c "$TEST_PEER" -t "$TEST_SECS" -R 2>&1 | grep -E "\[SUM\]|receiver" | tail -2
  else
    iperf3 -c "$TEST_PEER" -t "$TEST_SECS" 2>&1 | grep -E "\[SUM\]|sender|receiver" | tail -2
  fi
}

echo "=== RTL8159 10GbE tuning on $IFACE ==="
show_state

if [[ $DO_TEST -eq 1 ]]; then
  echo
  iperf_run tx
  iperf_run rx
fi

if [[ $REVERT -eq 1 ]]; then
  echo
  echo "--- reverting -------------------------------------------------------"
  for irq in $(nic_irqs); do
    write_to "/proc/irq/$irq/smp_affinity_list" "0-$(($(nproc) - 1))"
  done
  write_to "/sys/class/net/$IFACE/threaded" "0"
  run ip link set "$IFACE" mtu 1500
  echo
  show_state
  exit 0
fi

# 1. Move the xHCI interrupt(s) onto the P-cores.
PCORES=$(pcore_list)
echo
echo "--- 1. xHCI IRQ affinity -> P-cores ($PCORES) -------------------------"
if [[ -z "$PCORES" ]]; then
  echo "  could not read cpu_capacity, skipping" >&2
else
  for irq in $(nic_irqs); do
    write_to "/proc/irq/$irq/smp_affinity_list" "$PCORES"
  done
fi

# 2. Threaded NAPI: lets the poll worker be scheduled/pinned like a kthread.
echo
echo "--- 2. threaded NAPI --------------------------------------------------"
write_to "/sys/class/net/$IFACE/threaded" "1"

# 3. Jumbo frames, but only if the path actually carries them.
echo
echo "--- 3. MTU -> $MTU ----------------------------------------------------"
if [[ $DO_MTU -eq 0 ]]; then
  echo "  skipped (--no-mtu)"
elif [[ $DRY -eq 1 ]]; then
  echo "  would run: ip link set $IFACE mtu $MTU"
  echo "  then verify: ping -M do -s $((MTU - 28)) -c1 -W2 $TEST_PEER"
else
  old_mtu=$(cat "/sys/class/net/$IFACE/mtu")
  ip link set "$IFACE" mtu "$MTU"
  echo "  set mtu $MTU, probing $TEST_PEER with DF set..."
  if ping -M do -s $((MTU - 28)) -c 1 -W 2 "$TEST_PEER" >/dev/null 2>&1; then
    echo "  ok: $MTU byte frames reach $TEST_PEER"
  else
    echo "  jumbo frames do NOT survive the path -> restoring mtu $old_mtu" >&2
    ip link set "$IFACE" mtu "$old_mtu"
  fi
fi

echo
show_state

if [[ $DO_TEST -eq 1 ]]; then
  echo
  iperf_run tx
  iperf_run rx
fi

echo
echo "Note: runtime-only. Expect ~6.5-8 Gbit/s; single-lane SuperSpeed+ makes"
echo "true 10GbE line rate impossible on this machine."
