{ pkgs, ... }:
{
  # NixOS 26.05 switched the default D-Bus implementation from the reference
  # `dbus` daemon to `dbus-broker`. The built-in `dbus-implementation` switch
  # inhibitor only compares `/run/current-system/switch-inhibitors` with the
  # incoming generation's copy. A generation built before that file existed is
  # treated as having no inhibitors, so a `dbus` -> `dbus-broker` switch passes
  # the check, fails to reload D-Bus, leaves two message buses running, and
  # exits with status 4 even though the configuration was applied.
  #
  # Inspect the running unit instead: if the implementation differs, refuse the
  # in-place switch and tell the user to use `nixos-rebuild boot` + reboot.
  system.preSwitchChecks.dbusImplementation = ''
    case "''${2-}" in
      boot|dry-activate)
        ;;
      *)
        new_unit="$1/etc/systemd/system/dbus.service"
        old_unit="/run/current-system/etc/systemd/system/dbus.service"
        if [ -e "$new_unit" ] && [ -e "$old_unit" ]; then
          new_broker=0
          old_broker=0
          ${pkgs.gnugrep}/bin/grep -q dbus-broker-launch "$(${pkgs.coreutils}/bin/readlink -f "$new_unit")" && new_broker=1 || true
          ${pkgs.gnugrep}/bin/grep -q dbus-broker-launch "$(${pkgs.coreutils}/bin/readlink -f "$old_unit")" && old_broker=1 || true
          if [ "$new_broker" != "$old_broker" ]; then
            if [ "$old_broker" = 1 ]; then old_impl=dbus-broker; else old_impl=dbus; fi
            if [ "$new_broker" = 1 ]; then new_impl=dbus-broker; else new_impl=dbus; fi
            echo "D-Bus implementation changes from $old_impl to $new_impl." >&2
            echo "An in-place switch cannot safely reload D-Bus; use 'nixos-rebuild boot' and reboot." >&2
            exit 1
          fi
        fi
        ;;
    esac
  '';
}
