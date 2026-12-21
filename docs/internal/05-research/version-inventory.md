---
status: living
version: 0.1.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0004]
---

# Inventario de versiones (snapshot 2026-12-21)

**Regla de oro:** la versión efectiva la fija `flake.lock`, no este documento.
Esta tabla es un snapshot fechado para planificar; se re-verifica con
`nix flake metadata` antes de cada release.

## Canales y ramas

| Componente | Fuente | Versión / revisión |
|---|---|---|
| nixpkgs stable | rama `nixos-26.11` | `278fc0985ac9e8660f513971a9192699f0b63dd1` |
| nixpkgs unstable | rama `nixos-unstable` | `23bf3288d87fd6d46b0f2ef6e7050b770839f5d6` |
| Home Manager | rama `release-26.11` | `9119e111003c5f7bacaf5c51e554f93d8c32f1f1` |
| Nix (CLI/daemon) | NixOS/nix | 2.36.1 |

## Herramientas del stack

| Componente | Versión verificada |
|---|---|
| import-tree | v0.3.0 (upstream canónico: denful/import-tree) |
| sops | v3.13.3 |
| age | v1.4.0 |
| dnscontrol | v5.13.0 upstream (nixpkgs: 5.12.0) |
| octoDNS | v1.22.0 |
| Grafana | v13.4.0 |
| Prometheus | v3.17.0 |
| Loki | v3.7.11 |
| Grafana Alloy | v1.23.0 |
| Headscale | v0.29.8 |
| Caddy | v2.11.9 |
| nixos-facter | v0.4.4 |
| disko | v1.13.0 |
| nixos-anywhere | 1.14.0 |
| nixos-generators | 1.8.0 |
| restic | v0.20.0 |
| comin | v0.15.0 |
| Colmena | v0.6.0 |
| nixd | 2.9.5 |
| nix-fast-build | 2.1.0 |

## Sin versión semántica fiable

flake-parts, nix-wrapper-modules, sops-nix, Attic, srvos, impermanence,
treefmt-nix y git-hooks.nix no publican releases/tags estables en GitHub:
se fijan por revisión en `flake.lock`. No se inventa un número.

## Nota sobre nixos-26.11

Verificado: el canal `nixos-26.11` existe y devuelve una revisión de nixpkgs;
la VM auditada reporta NixOS 26.11 "Zokor" (26.11.2683). [V]
