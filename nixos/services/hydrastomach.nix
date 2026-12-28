{ self, config, ... }:
let
  keyName = "hydrastomach";
  secretKeyFile = "/etc/nix/secret-key";
  publicKeyFile = "/etc/nix/secret-key.pub";
in
{
  services.nix-serve = {
    enable = true;
    port = 5000;
    secretKeyFile = secretKeyFile;
  };

  systemd.services.nix-serve-keygen = {
    description = "Generate the nix-serve signing key if missing";
    before = [ "nix-serve.service" ];
    requiredBy = [ "nix-serve.service" ];

    serviceConfig = {
      Type = "oneshot";
      UMask = "0077";
    };

    script = ''
      if [ -s ${secretKeyFile} ]; then
        if [ ! -s ${publicKeyFile} ]; then
          ${config.nix.package}/bin/nix key convert-secret-to-public < ${secretKeyFile} > ${publicKeyFile}
        fi
        exit 0
      fi
      mkdir -p /etc/nix
      ${config.nix.package}/bin/nix key generate-secret --key-name ${keyName} > ${secretKeyFile}
      ${config.nix.package}/bin/nix key convert-secret-to-public < ${secretKeyFile} > ${publicKeyFile}
      echo "nix-serve: generated $(cat ${publicKeyFile})"
    '';
  };
}
