---
status: draft
version: 0.1.0
updated: 2026-12-22
owner: enerby
adr: [ADR-0004]
---

# Política de pins del flake

Cómo se mantiene `flake.lock`: qué follows están permitidos, cuándo se
actualiza, quién lo revisa y qué no se automatiza. La verifica
`tools/check-pins.sh` en el job `pins` de `.github/workflows/flake-check.yml`.

## Reglas de follows

| Input | Regla |
|---|---|
| `nixpkgs` | pin propio (stable, `nixos-26.11`); nunca sigue a otro input. |
| `nixpkgs-unstable` | pin propio (unstable); **nunca** `follows = "nixpkgs"`. |
| `home-manager` | `inputs.nixpkgs.follows = "nixpkgs"`. |
| `wrappers` | `inputs.nixpkgs.follows = "nixpkgs"`. |
| `sops-nix`, `impermanence` | `inputs.nixpkgs.follows = "nixpkgs"`. |
| `flake-parts` | `nixpkgs-lib` pinneado; sin input `nixpkgs` ni follows a él. |
| `import-tree` | sin input `nixpkgs`. |

Regla general: toda arista llamada `nixpkgs` en el lock debe resolver al nodo
`nixpkgs` raíz. `nixpkgs-unstable` es la única segunda instancia (ADR-0004) y
nunca puede ser destino de un follows.

`flake-parts` usa `nixpkgs-lib` (solo la librería): seguirlo al `nixpkgs` del
sistema mezclaría la librería de flake-parts con la de nixpkgs sin necesidad.
`import-tree` no consume nixpkgs y no debe ganar ese input.

## Cuándo se actualiza

- **Renovate** (`renovate.json`), siempre con PR:
  - `nixpkgs-unstable`: semanal, lunes 00:00-03:00.
  - `nixpkgs` stable: mensual, día 1, 00:00-03:00.
  - Resto de inputs nix: agrupados; `lockFileMaintenance` mensual.
- **Manual**: `nix flake update <input>` (o `nix flake update`) y su PR.
- Un cambio en `flake.nix` (input nuevo o follows) se commitea junto con el
  `flake.lock` regenerado en el mismo commit. `flake.lock` nunca se edita a
  mano.

## Quién revisa

- Todo PR que toque `flake.lock` lo revisa `enerby`, owner del repo. El bot
  abre el PR; el merge es siempre manual.
- **Input nuevo**: justificar por qué hace falta, revisar el origen
  (owner/repo de confianza) y que cumpla las reglas de follows. Sin
  justificación, se rechaza.
- Un PR de pins debe pasar `flake-check` (job `eval` y build de `enerbyvm`)
  antes de mergear.

## Nada de auto-merge de nixpkgs

`renovate.json` fija `automerge: false` para `nixpkgs` y `nixpkgs-unstable`.
Ningún bot actualiza nixpkgs sin revisión: un bump de nixpkgs cambia miles de
derivaciones y debe evaluarse y construirse en CI.

## Cómo se verifica

```bash
bash tools/check-pins.sh
```

El script exige que `flake.lock` exista y esté rastreado por git, que cada
nodo tenga `locked` (`rev`/`path` + `narHash`) o un follows que resuelva, y que
se cumplan las reglas de arriba. Imprime la tabla input → rev corto → narHash
corto y falla con mensaje claro si algo no cumple.

Para probar un caso negativo sin tocar el lock real:

```bash
jq '.nodes.root.inputs["nixpkgs-unstable"] = "nixpkgs"' flake.lock > /tmp/flake.lock.roto
bash tools/check-pins.sh /tmp/flake.lock.roto   # debe fallar
```

Con una ruta explícita el script omite la comprobación de tracking de git.