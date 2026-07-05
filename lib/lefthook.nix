{ inputs, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      system,
      config,
      ...
    }:
    let
      # Fail the commit when a secret is no longer encrypted to the recipients
      # that .sops.yaml would assign it (i.e. you forgot `sops updatekeys`).
      # Works by re-keying a throwaway copy and checking whether it changed.
      rekey-check = pkgs.writeShellApplication {
        name = "sops-rekey-check";
        runtimeInputs = [
          pkgs.sops
          pkgs.diffutils
          pkgs.coreutils
        ];
        text = ''
          shopt -s nullglob
          files=(secrets/*.yaml)
          [ ''${#files[@]} -eq 0 ] && exit 0

          needs_rekey=0
          for f in "''${files[@]}"; do
            tmp="secrets/.rekey-check.$$.$(basename "$f")"
            cp "$f" "$tmp"
            trap 'rm -f "$tmp"' EXIT
            if sops updatekeys --yes "$tmp" >/dev/null 2>&1; then
              if ! diff -q "$f" "$tmp" >/dev/null 2>&1; then
                echo "✗ $f is not encrypted to the current .sops.yaml recipients"
                needs_rekey=1
              fi
            else
              echo "✗ could not check $f (is your age key available?)"
              needs_rekey=1
            fi
            rm -f "$tmp"
          done

          if [ "$needs_rekey" -ne 0 ]; then
            echo "run: sops updatekeys secrets/*.yaml"
            exit 1
          fi
        '';
      };

      lefthook = inputs.lefthook-nix.lib.${system}.run {
        src = inputs.self;
        config = {
          pre-commit.commands = {
            treefmt.run = "${config.treefmt.build.wrapper}/bin/treefmt --fail-on-change --no-cache {staged_files}";
            sops-rekey = {
              glob = "{.sops.yaml,secrets/*.yaml}";
              run = lib.getExe rekey-check;
            };
          };
        };
      };
    in
    {
      devshells.default = {
        packages = [ rekey-check ];

        env = [
          {
            name = "LEFTHOOK_BIN";
            value = toString (
              pkgs.writeShellScript "lefthook-dumb-term" ''
                exec env TERM=dumb ${lib.getExe pkgs.lefthook} "$@"
              ''
            );
          }
        ];

        devshell.startup.lefthook.text = lefthook.shellHook;
      };
    };
}
