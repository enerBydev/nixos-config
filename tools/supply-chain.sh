#!/usr/bin/env bash
# Genera el SBOM CycloneDX y el reporte de vulnerabilidades del cierre de un host.
#
# Uso: tools/supply-chain.sh [host] [directorio-salida]
#   host               nombre en nixosConfigurations (por defecto: enerbyvm)
#   directorio-salida  destino de los artefactos (por defecto: supply-chain-out/<host>)
#
# No falla por vulnerabilidades encontradas: vulnix sale con código distinto de 0
# cuando hay hallazgos y aquí solo se registra. Sí falla si no se puede construir
# el toplevel o si sbomnix no puede generar el SBOM.
set -euo pipefail

HOST="${1:-enerbyvm}"
OUT_DIR="${2:-supply-chain-out/${HOST}}"

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

echo "==> Construyendo el toplevel de ${HOST}"
TOPLEVEL="$(nix build ".#nixosConfigurations.${HOST}.config.system.build.toplevel" --print-out-paths --no-link)"
echo "    $TOPLEVEL"

echo "==> Generando SBOM CycloneDX con sbomnix"
# sbomnix escribe también sbom.spdx.json y sbom.csv por defecto; aquí solo
# interesa CycloneDX, así que se ejecuta dentro del directorio de salida y se
# descartan los formatos no pedidos.
(
  cd "$OUT_DIR"
  nix run nixpkgs#sbomnix -- "$TOPLEVEL" --cdx sbom.cdx.json
  rm -f sbom.spdx.json sbom.csv
)

echo "==> Escaneando vulnerabilidades con vulnix (informativo)"
set +e
nix run nixpkgs#vulnix -- --closure "$TOPLEVEL" --json \
  --cache-dir "${VULNIX_CACHE_DIR:-$OUT_DIR/vulnix-cache}" \
  > "$OUT_DIR/vulnix.json" 2> "$OUT_DIR/vulnix.err"
VULNIX_STATUS=$?
set -e
printf 'vulnix_exit=%s\n' "$VULNIX_STATUS" > "$OUT_DIR/vulnix.status"
case "$VULNIX_STATUS" in
  0) echo "    vulnix: sin vulnerabilidades conocidas" ;;
  2) echo "    vulnix: hallazgos activos (o error de runtime); ver vulnix.json y vulnix.err" ;;
  *) echo "    vulnix: error (código $VULNIX_STATUS); ver vulnix.err" ;;
esac

echo "==> Artefactos"
printf '    %s\n' "$OUT_DIR/sbom.cdx.json" "$OUT_DIR/vulnix.json" "$OUT_DIR/vulnix.status"
