#!/usr/bin/env bash
# Sincroniza la zona DNS declarada en dns/ con Cloudflare usando octoDNS.
#
# Sin argumentos hace un preview (dry-run); con --doit aplica el plan.
# Uso: tools/dns-sync.sh [opciones de octodns-sync]
#   tools/dns-sync.sh           # preview
#   tools/dns-sync.sh --doit    # aplica
#
# Requiere el token en el entorno:
#   export CLOUDFLARE_API_TOKEN="$(cat ~/.config/sdn/cloudflare-api-token)"
set -euo pipefail

: "${CLOUDFLARE_API_TOKEN:?CLOUDFLARE_API_TOKEN no está definido en el entorno}"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"
cd "$REPO_ROOT"

# `nix shell` no mezcla el PYTHONPATH de paquetes Python distintos: octodns y
# octodns-providers.cloudflare viven en cierres separados. Se compone el
# PYTHONPATH con el provider y sus dependencias para que octodns lo importe.
PROVIDER="$(nix build --print-out-paths --no-link nixpkgs#octodns-providers.cloudflare)"
PYTHONPATH="$(
  nix-store -qR "$PROVIDER" | while IFS= read -r path; do
    for site in "$path"/lib/python*/site-packages; do
      [[ -d "$site" ]] && printf '%s:' "$site"
    done
  done
)"
export PYTHONPATH="${PYTHONPATH%:}"

nix shell nixpkgs#octodns nixpkgs#octodns-providers.cloudflare -c \
  octodns-sync --config-file dns/config.yaml "$@"
