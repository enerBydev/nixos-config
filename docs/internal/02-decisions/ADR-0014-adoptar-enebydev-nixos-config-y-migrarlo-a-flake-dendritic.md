---
id: ADR-0014
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0014: Adoptar enebydev/nixos-config como repo del proyecto y migrarlo a flake dendritic

## Contexto

Se importó el repo privado `enebydev/nixos-config` (commit inicial a9ddfcc,
«Configuración inicial de NixOS 26.11: COSMIC, zsh, Home Manager y toolchain»)
como base del proyecto. Contiene una configuración monolítica
(`configuration.nix` + `hardware-configuration.nix` generado), sin
`flake.nix`, con Home Manager importado por canal (`<home-manager/nixos>`),
COSMIC como escritorio, zsh, direnv, git y OpenSSH. El hardware es una VM QEMU
con btrfs y subvolúmenes `home`/`nix`. Las pruebas se harán contra esa VM por
SSH.

## Decisión

Se adopta `enebydev/nixos-config` como único repositorio del proyecto y se
migra de forma incremental a un flake dendritic:

1. `hardware-configuration.nix` pasa a ser un módulo de host versionado.
2. `<home-manager/nixos>` se sustituye por el módulo flake de Home Manager con
   `useGlobalPkgs` (ADR-0005).
3. `configuration.nix` se descompone en `modules/system`, `modules/features`
   y `modules/hosts` (ADR-0002, ADR-0003).
4. Los secretos y credenciales no se versionan; se gestionan con sops-nix
   (ADR-0006).

La VM de pruebas se usa como entorno de validación; sus credenciales no se
documentan en el repo.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Crear un repo nuevo desde cero | Se perdería la config real ya probada en la VM. |
| Quedarse con canales y `configuration.nix` | No cumple pureza, modularidad ni rollback atómico. |
| Migrar todo de golpe | Alto riesgo de romper la VM; se prefiere incremental. |

## Consecuencias

**Positivas**: se parte de un sistema real y verificable; la VM permite probar cada fase.
**Negativas**: deuda inicial (monolito, HM por canal, hardware config generado) que hay que ir eliminando.
**Riesgos**: romper el login o el boot de la VM durante la migración. Mitigación: build-vm y generaciones de rollback antes de cada cambio.

## Evidencia y fuentes

- [V] `git log` y `git remote -v` del repo: origen `git@github.com:enerBydev/nixos-config.git`.
- [V] `configuration.nix` importa `<home-manager/nixos>`.
- [V] `hardware-configuration.nix`: btrfs con subvolúmenes, swap y perfil qemu-guest.

## Seguimiento

- TASK de migración en el [plan](../04-planning/implementation-plan.md).
- Ver ADR-0005 y ADR-0006.
