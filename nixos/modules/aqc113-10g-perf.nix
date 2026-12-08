# 10GbE through the Thunderbolt PCIe-C tunnel (AQC113 / atlantic) on Apple
# silicon.  Pair with nixos/modules/aqc113.nix, which enables the driver.
#
# Why: the DART invalidates its TLB on every DMA map and, in strict mode, on
# every unmap as well -- synchronously, busy-polled under a spinlock with IRQs
# off (apple_dart.c: apple_dart_iotlb_sync_map, apple_dart_t8110_tlb_wait).
# All seven devices behind the tunnel share one CIO DART, so every queue of
# every device funnels through that one op.  Measured with kernel pktgen, with
# no TCP or sockets in the way: 3.08 Gbit/s at 4900 byte frames on one queue,
# and no scaling to four or eight queues (3.80 / 3.51) -- throughput tracks
# bytes per DMA mapping, not bandwidth.  perf put 47.7% of the packet path
# inside apple_dart_iotlb_sync_map, and 60.9% remained after the flush queue
# was enabled: that remainder is the map-side flush, which lazy invalidation
# cannot remove.  Receive capped out the same way, and the NIC's RX FIFO
# overflowed (InPackets 3933767 vs InPacketsDma 3312586) so it paused the
# sender.
#
# What is switched on here:
#
#   * kernel-0002, applied in nixos/modules/aurora.nix, drops the map-side
#     invalidate for flush-queue domains.  With the flush queue below active,
#     receive went from ~2.6-2.9 to ~3.7-4.5 Gbit/s on this machine.
#
#   * the udev rule putting the tunnel's IOMMU group on the deferred flush
#     queue (DMA-FQ).  It is needed because apple_dart_def_domain_type() pins
#     tunneled PCIe to a plain strict DMA domain ("Tunneled PCIe is
#     untrusted"), so boot.kernelParams iommu.strict=0 alone never reaches
#     this device.  DMA -> DMA-FQ is the one default-domain change the kernel
#     allows while drivers are bound (iommu.c iommu_group_store_type), which is
#     why a udev rule works at boot and on dock hotplug.  The group number is
#     not stable across kernels -- it moved from 27 to 29 between two 7.3.0
#     builds -- hence looking it up from the device instead of hardcoding it.
#
#   * one switch for all of it: the script below acts only when
#     iommu.strict=0 is on the kernel command line, which
#     nixos/hosts/wannabethinkpad-hw.nix sets.  Drop that parameter and the
#     tunnel stays on strict invalidation.
#
# Read the trade-off before switching.  A flush queue releases an IOVA only
# after its grace period (~10 ms), so a page handed back to the kernel can stay
# reachable from the Thunderbolt port for that long: the usual x86 lazy-DMA
# trade-off, but here on an untrusted port.  kernel-0002 additionally assumes
# flush_iotlb_all() clears cached miss entries on every DART generation --
# worth a maintainer's review -- and it does nothing without DMA-FQ.
#
# What is deliberately NOT here, and why:
#
#   atlantic rxpageorder, which raises the RX page order to cut map/unmap
#   pairs.  On x86 that is the fix, because a 4 KiB page covers only two of the
#   driver's 2 KiB RX buffers.  This kernel is built with
#   CONFIG_ARM64_16K_PAGES=y, so the default order 0 already covers eight
#   buffers, and measured receive was flat from order 0 to order 3 (3.7-4.5
#   Gbit/s at any order, repeated).  Worse, order 3 means 128 KiB physically
#   contiguous, allocated with GFP_ATOMIC by aq_alloc_rxpages() during the ring
#   prefill -- about 32 of them per queue at the default 2048-descriptor ring,
#   eight queues.  That failed during boot on this machine: aq_ndev_open()
#   returned -ENOMEM, NetworkManager logged "do-change-link failure 12 (Cannot
#   allocate memory)", and the interface never came up.  A failed open also
#   leaves the driver wedged: retries keep failing until the device is unbound
#   and bound again,
#
#     echo 0001:03:00.0 > /sys/bus/pci/drivers/atlantic/unbind
#     echo 0001:03:00.0 > /sys/bus/pci/drivers/atlantic/bind
#
#   The knob itself is still handy for experiments (~/nic-10g/0001-*.patch),
#   and /sys/module/atlantic/parameters/rxpageorder is writable at runtime, so
#   setting it by hand is the safe way to try a value.
#
# Also not covered: MTU (NetworkManager owns the link; 5000 measured about
# +0.6 Gbit/s on TX over 1500), and MaxPayload/MaxReadReq 128 along the
# emulated tunnel link, which pktgen shows is not the limiter.
{
  lib,
  pkgs,
  ...
}:
let
  tunnelFlushQueue = pkgs.writeShellScriptBin "iommu-tunnel-flush-queue" ''
    # Switch the IOMMU group of a Thunderbolt (PCI domain 0001:) device to the
    # deferred flush queue.  Idempotent: the rule fires once per device in the
    # group, and every call after the first sees a type other than DMA.
    PATH="${lib.makeBinPath [ pkgs.coreutils ]}:$PATH"
    dev="''${1:-}"
    [ -n "$dev" ] || exit 0
    # One switch for the whole feature: without iommu.strict=0 on the kernel
    # command line the tunnel keeps strict invalidation and this does nothing.
    case "$(cat /proc/cmdline)" in
      *iommu.strict=0*) ;;
      *) exit 0 ;;
    esac
    group=""
    for _ in $(seq 20); do
      group=$(readlink -f "/sys/bus/pci/devices/$dev/iommu_group" 2>/dev/null)
      [ -e "$group/type" ] && break
      sleep 0.1
    done
    [ -e "$group/type" ] || exit 0
    [ "$(cat "$group/type")" = DMA ] || exit 0
    echo DMA-FQ > "$group/type" 2>/dev/null || exit 0
    echo "iommu $(basename "$group"): DMA -> $(cat "$group/type") ($dev)"
  '';
in
{
  # Kernel patches: see nixos/modules/aurora.nix, which applies them to the
  # kernel source rather than to boot.kernelPatches.

  services.udev.extraRules = ''
    # PCI domain 0001: is the PCIe-C tunnel of the USB4/Thunderbolt port.
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0001:*", RUN+="${tunnelFlushQueue}/bin/iommu-tunnel-flush-queue %k"
  '';
}
