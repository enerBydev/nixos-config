---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: [ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0007, ADR-0008, ADR-0010, ADR-0011, ADR-0012]
---

# Roadmap

Sin fechas: se planifica por **dependencias y criterios de salida**. Cada fase
produce un sistema verificable y actualiza la documentación antes de avanzar.

## Estado

| Fase | Objetivo | Entregables | Criterio de salida | Estado |
|---|---|---|---|---|
| R0 | Gobernanza y documentación | docs/, ADRs, check-docs | check-docs en verde; Spec v0.1 revisada | En curso |
| R1 | Esqueleto del flake | flake.nix, parts.nix, devShell, formatter/hooks | `nix flake show` evalúa; `nix fmt` sin diffs | Pendiente |
| R2 | Núcleo del sistema | host de ejemplo, core, usuarios, boot, nix settings, overlays | Vagando con `build-vm` y login | Pendiente |
| R3 | Features y wrappers base | zsh, git, terminal; contrato de feature | Wrapper ejecuta y módulo NixOS instala el paquete | Pendiente |
| R4 | Home Manager | integración HM, módulos de usuario | HM aplica en el host piloto | Pendiente |
| R5 | Host piloto y VM | hardware config, checks, VM test | Boot + login + secreto en VM | Pendiente |
| R6 | Secretos | .sops.yaml, secrets, hashedPasswordFile, rotación | Descifra en VM con modo correcto | Pendiente |
| R7 | CI y caché | checks de todos los hosts, CI, Attic, Renovate | CI verde y builds cacheados | Pendiente |
| R8 | Despliegue | Colmena, comin, notificaciones | Dos hosts desplegados, uno push y uno pull | Pendiente |
| R9 | Servidores y observabilidad | perfil server, Prometheus/Grafana/Loki/Alloy, proxy, DNS | Dashboards y alertas funcionando | Pendiente |
| R10 | Malla Zero-Trust | Headscale, nodos, secretos por host | Dos nodos unidos y desplegables | Pendiente |
| R11 | Backups y DR | impermanence, restic, restore test, DR | Restore real verificado | Pendiente |
| R12 | Hardening y v1.0 | revisión de seguridad, SBOM, auditoría docs | Todos los criterios de la Spec | Pendiente |

## Dependencias

`mermaid
flowchart LR
  R0 --> R1 --> R2 --> R3 --> R4 --> R5 --> R6 --> R7 --> R8
  R7 --> R9 --> R10 --> R11 --> R12
  R8 --> R9
`

## Reglas

- No se avanza de fase si el criterio de salida no está verificado.
- Una fase puede cerrar parcialmente (p. ej. solo x86_64) si se documenta.
- Cada fase actualiza el estado del [plan](implementation-plan.md) y de la [Spec](../01-architecture/architecture-specification.md).
