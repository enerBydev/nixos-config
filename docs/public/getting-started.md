---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Getting started

> **En construcción.** El flake aún no existe; esta guía se completa en la fase R1.

## Requisitos

- Nix con flakes habilitados.
- Linux `x86_64-linux` (soporte activo) y opcionalmente `aarch64-linux`.
- Acceso SSH al host de destino para instalación o despliegue.

## Cuando el flake esté disponible

`bash
git clone <repo> nixos-config
cd nixos-config
nix develop
nix flake check
`

## Hosts

Ver la tabla de [Architecture](architecture.md).
