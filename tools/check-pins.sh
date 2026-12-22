#!/usr/bin/env bash
# Verifica la política de pins de flake.lock.
# Política: docs/internal/04-planning/pin-policy.md
#
# Uso: tools/check-pins.sh [ruta-a-flake.lock]
#   Sin argumento comprueba el flake.lock del repo (y que git lo rastree).
#   Con argumento permite probar una copia modificada sin tocar el lock real;
#   en ese caso no se comprueba el tracking de git.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)" \
  || { echo "ERROR: tools/check-pins.sh debe vivir dentro de un repo git" >&2; exit 1; }

LOCK="${1:-flake.lock}"
if [[ "$LOCK" != "flake.lock" ]]; then
  LOCK="$(cd -- "$(dirname -- "$LOCK")" && pwd)/$(basename -- "$LOCK")"
fi
cd "$REPO_ROOT"

fail() { echo "ERROR: $*" >&2; exit 1; }

command -v jq >/dev/null 2>&1 \
  || fail "jq no está instalado (lo usa este script para leer flake.lock)"
[[ -f "$LOCK" ]] || fail "no existe $LOCK"

if [[ "$LOCK" == "flake.lock" || "$LOCK" == "$REPO_ROOT/flake.lock" ]]; then
  git ls-files --error-unmatch -- flake.lock >/dev/null 2>&1 \
    || fail "flake.lock no está rastreado por git; haz 'git add flake.lock'"
fi

jq -e . "$LOCK" >/dev/null 2>&1 || fail "$LOCK no es JSON válido"

JQ_PROGRAM="$(cat <<'JQ'
# Devuelve una línea por cada incumplimiento de la política de pins.

def resolve($nodes; $path):
  # Los follows del lock son rutas absolutas desde root; si un tramo
  # intermedio es a su vez follows, se vuelve a empezar desde root.
  def go($cur; $rest):
    if ($rest | length) == 0 then {ok: true, target: $cur}
    else $rest[0] as $p
      | ($nodes[$cur].inputs[$p]? // null) as $v
      | if $v == null then {ok: false, why: "\($p) no existe bajo \($cur)"}
        elif ($v | type) == "string" then go($v; $rest[1:])
        else go("root"; $v + $rest[1:])
        end
    end;
  go("root"; $path);

def follows_to($nodes; $node; $input; $expected):
  ($nodes[$node].inputs[$input]? // null) as $v
  | if $v == null then "\($node).\($input): falta el follows a \($expected)"
    else resolve($nodes; (if ($v | type) == "string" then [$v] else $v end)) as $r
      | if ($r.ok | not) then "\($node).\($input): follows inválido (\($r.why))"
        elif $r.target != $expected
        then "\($node).\($input): sigue a \($r.target), se esperaba \($expected)"
        else empty
        end
    end;

.nodes as $n
| $n.root.inputs as $root
| [
    # Cada nodo no-root tiene locked con rev/path y narHash.
    ($n | to_entries[] | select(.key != "root")
      | select((.value.locked.narHash // "") == ""
               or ((.value.locked.rev // .value.locked.path // "") == ""))
      | "\(.key): nodo sin locked completo (rev/path + narHash)"),

    # Nodos clave presentes.
    ((["flake-parts", "home-manager", "import-tree", "nixpkgs", "nixpkgs-unstable", "wrappers"]
      - ($n | keys))[]
     | "\(.): nodo requerido ausente en flake.lock"),

    # Referencias directas a nodos existentes.
    ($n | to_entries[] | .key as $k | (.value.inputs // {}) | to_entries[]
      | select(.value | type == "string") | .value as $ref
      | select($n[$ref] == null)
      | "\($k).\(.key): referencia al nodo inexistente \($ref)"),

    # Follows que resuelven.
    ($n | to_entries[] | .key as $k | (.value.inputs // {}) | to_entries[]
      | select(.value | type == "array") | . as $e
      | resolve($n; $e.value) as $r
      | select($r.ok | not)
      | "\($k).\($e.key): follows inválido (\($r.why))"),

    # nixpkgs-unstable es una instancia propia, nunca follows de nixpkgs.
    (if ($root["nixpkgs-unstable"] | type) != "string"
        or $root["nixpkgs-unstable"] != "nixpkgs-unstable"
     then "root.nixpkgs-unstable: debe ser un input propio, no un follows (\($root["nixpkgs-unstable"] | tojson))"
     else empty end),
    (if $root.nixpkgs != "nixpkgs"
     then "root.nixpkgs: debe apuntar al nodo nixpkgs (\($root.nixpkgs | tojson))"
     else empty end),

    # Inputs que consumen nixpkgs: siguen al nixpkgs raíz.
    follows_to($n; "home-manager"; "nixpkgs"; "nixpkgs"),
    follows_to($n; "wrappers"; "nixpkgs"; "nixpkgs"),

    # flake-parts: nixpkgs-lib pinneado y sin input nixpkgs.
    (if $n["flake-parts"].inputs.nixpkgs != null
     then "flake-parts.nixpkgs: no debe existir (usa nixpkgs-lib)"
     else empty end),
    (if ($n["flake-parts"].inputs["nixpkgs-lib"]? | type) != "string"
     then "flake-parts.nixpkgs-lib: debe estar pinneado, no ser follows"
     else empty end),

    # import-tree no usa nixpkgs.
    (if $n["import-tree"].inputs.nixpkgs != null
     then "import-tree.nixpkgs: no debe existir"
     else empty end),

    # Regla general: toda arista llamada nixpkgs apunta al nixpkgs raíz.
    ($n | to_entries[] | .key as $k | (.value.inputs // {}) | to_entries[]
      | select(.key == "nixpkgs") | . as $e
      | resolve($n; (if ($e.value | type) == "string" then [$e.value] else $e.value end)) as $r
      | select($r.ok and $r.target != "nixpkgs")
      | "\($k).nixpkgs: sigue a \($r.target); debe seguir al nixpkgs raíz")
  ]
| unique
| .[]
JQ
)"

VIOLATIONS="$(jq -r "$JQ_PROGRAM" "$LOCK")"
if [[ -n "$VIOLATIONS" ]]; then
  echo "ERROR: flake.lock incumple la política de pins:" >&2
  while IFS= read -r line; do
    echo "  - $line" >&2
  done <<< "$VIOLATIONS"
  echo "" >&2
  echo "Consulta docs/internal/04-planning/pin-policy.md." >&2
  exit 1
fi

echo "==> flake.lock: $(jq '.nodes | length - 1' "$LOCK") inputs"
printf '%-24s %-14s %s\n' "INPUT" "REV" "NARHASH"
jq -r '.nodes | to_entries[] | select(.key != "root")
  | [.key, (.value.locked.rev // "-")[0:12], (.value.locked.narHash // "-")[0:19]]
  | @tsv' "$LOCK" \
  | sort -k1,1 \
  | while IFS=$'\t' read -r name rev narhash; do
      printf '%-24s %-14s %s\n' "$name" "$rev" "$narhash"
    done
echo "OK: política de pins cumplida."