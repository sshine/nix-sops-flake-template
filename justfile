# List available recipes
default:
    @just --list

# Format the tree with treefmt
fmt:
    treefmt

# Type-check the flake wiring
check:
    nix flake check

# Edit (or create) an encrypted secret
edit file="secrets/hetzner.yaml":
    sops {{file}}

# Re-encrypt every secret after changing .sops.yaml
rekey:
    sops updatekeys secrets/*.yaml

# Check whether any secret needs re-encrypting (the pre-commit hook)
rekey-check:
    sops-rekey-check

# Decrypt a secret to stdout
show file="secrets/hetzner.yaml":
    sops decrypt {{file}}

# Print your age public key
age-pubkey:
    age-keygen -y ~/.config/sops/age/keys.txt
