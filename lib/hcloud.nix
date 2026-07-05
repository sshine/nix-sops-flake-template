{ ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    {
      devshells.default = {
        commands = [
          {
            name = "hcloud";
            help = "hcloud with HCLOUD_TOKEN decrypted from secrets/hetzner.yaml";
            command = ''
              token=$(${lib.getExe pkgs.sops} decrypt "$PRJ_ROOT/secrets/hetzner.yaml" \
                        | ${lib.getExe pkgs.yq-go} -r .hcloud_token)
              HCLOUD_TOKEN="$token" ${lib.getExe pkgs.hcloud} "$@"
            '';
          }
        ];
      };
    };
}
