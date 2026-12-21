---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: [ADR-0012]
---

# Plan de implementación

Estados: **todo**, **doing**, **blocked**, **done**.
Definition of Done por tarea: código + documentación actualizada + verificación
ejecutada + enlace desde el ADR o Spec afectado.

## R0. Gobernanza

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-001 | Inicializar git y estructura docs | - | repo + docs/ | `git status` limpio | todo |
| TASK-002 | Revisar y congelar Spec v0.1 | TASK-001 | Spec approved | Revisión | todo |
| TASK-003 | Verificador de documentación | TASK-001 | tools/check-docs.sh | Script en verde | todo |

## R1. Esqueleto del flake

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-004 | flake.nix con inputs y mkFlake | TASK-002 | flake.nix | `nix flake show` | todo |
| TASK-005 | parts.nix (systems + wrappers module) | TASK-004 | parts.nix | evalúa | todo |
| TASK-006 | Devshell (nixd, statix, deadnix, sops, age, nh) | TASK-004 | devShells.default | `nix develop` | todo |
| TASK-007 | treefmt + git-hooks | TASK-006 | formatting.nix | `nix fmt` | todo |

## R2. Núcleo del sistema

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-008 | Host de ejemplo (default.nix) | TASK-005 | nixosConfigurations.demo | evalúa | todo |
| TASK-009 | system/core (boot, user, locale, nix) | TASK-008 | módulos core | build toplevel | todo |
| TASK-010 | Usuario declarativo | TASK-009 | user.nix | login en VM | todo |
| TASK-011 | nix.settings + overlays + allowUnfree | TASK-009 | nix.nix | evalúa y build | todo |
| TASK-012 | Segunda instancia unstable + allowlist | TASK-011 | unstable.nix | paquete de unstable construye | todo |

## R3. Features y wrappers

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-013 | Contrato de feature documentado | TASK-012 | SPEC-04 actualizada | Revisión | todo |
| TASK-014 | Feature zsh con wrapper nativo | TASK-012 | features/zsh | wrapper ejecuta | todo |
| TASK-015 | Módulo NixOS que instala el wrapper | TASK-014 | nixosModules.zsh | shell por defecto en VM | todo |
| TASK-016 | Override de wrapper sin repetir lista | TASK-014 | patrón documentado | override por host | todo |

## R4. Home Manager

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-017 | HM como módulo NixOS | TASK-015 | home/default.nix | HM aplica en VM | todo |
| TASK-018 | Módulos de usuario base (git, zsh, editor) | TASK-017 | home/features/* | login y dotfiles | todo |
| TASK-019 | Paquetes de wrapper en HM | TASK-017 | home/packages.nix | binario disponible | todo |

## R5. Host piloto y VM

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-020 | Hardware config versionado | TASK-018 | hosts/demo/hardware.nix | build puro | todo |
| TASK-021 | Check de build por host | TASK-020 | checks/default.nix | flake check | todo |
| TASK-022 | VM test boot + login | TASK-021 | checks/vm-tests.nix | runNixOSTest verde | todo |

## R6. Secretos

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-023 | .sops.yaml y clave age | TASK-022 | reglas por host | sops -d | todo |
| TASK-024 | sops-nix en sistema | TASK-023 | secrets/default.nix | /run/secrets en VM | todo |
| TASK-025 | Contraseña por hashedPasswordFile | TASK-024 | user.nix | login con secreto | todo |
| TASK-026 | sops-nix en HM | TASK-024 | home secrets | dotfile secreto | todo |
| TASK-027 | Rotación documentada | TASK-023 | runbook | Prueba de updatekeys | todo |

## R7. CI y caché

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-028 | Checks de todos los hosts | TASK-022 | checks | flake check --all-systems | todo |
| TASK-029 | CI (flake check + builds) | TASK-028 | workflow | CI verde | todo |
| TASK-030 | Attic desplegado | TASK-029 | caché + claves | build cacheado | todo |
| TASK-031 | Renovate | TASK-029 | configuración | PR de prueba | todo |

## R8. Despliegue

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-032 | Colmena en LAN | TASK-030 | deploy LAN | host actualizado | todo |
| TASK-033 | comin en cloud/malla | TASK-030 | deploy pull | host actualizado | todo |
| TASK-034 | Notificación ntfy | TASK-032 | alerta de deploy | notificación recibida | todo |

## R9. Servidores y observabilidad

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-035 | Perfil server (srvos base) | TASK-030 | attrs/server | build | todo |
| TASK-036 | Prometheus + Loki + Alloy + Alertmanager | TASK-035 | observability | métricas y logs | todo |
| TASK-037 | Grafana + dashboards (grafonnet) | TASK-036 | dashboards | dashboard provisionado | todo |
| TASK-038 | Caddy + ACME + DNSControl | TASK-035 | proxy + DNS | HTTPS válido | todo |
| TASK-039 | Contenedores de servicios | TASK-035 | oci-containers | servicio activo | todo |

## R10. Malla Zero-Trust

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-040 | Headscale | TASK-038 | headscale | nodo registrado | todo |
| TASK-041 | Unir hosts a la malla | TASK-040 | tailscale config | ping por mesh | todo |
| TASK-042 | Secretos por host en la malla | TASK-041 | creation_rules | cada host descifra lo suyo | todo |

## R11. Backups y DR

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-043 | impermanence por host | TASK-042 | persistence | reboot conserva lo declarado | todo |
| TASK-044 | restic offsite | TASK-043 | backup job | snapshot creado | todo |
| TASK-045 | Test de restore | TASK-044 | test | checksums iguales | todo |
| TASK-046 | Documento de DR | TASK-045 | runbook | Simulacro | todo |

## R12. Hardening y v1.0

| ID | Tarea | Depende | Entregable | Verificación | Estado |
|---|---|---|---|---|---|
| TASK-047 | Revisión de seguridad (SSH, firewall, secretos) | TASK-046 | checklist | Spec-12 | todo |
| TASK-048 | vulnix + SBOM | TASK-047 | reporte | Sin críticas sin triaje | todo |
| TASK-049 | Auditoría de documentación | TASK-048 | docs actualizadas | check-docs + revisión | todo |
| TASK-050 | Release v1.0 | TASK-049 | tag | Criterios de éxito del blueprint | todo |

## Camino crítico

R0 → R1 → R2 → R3 → R4 → R5 → R6 → R7 → R8 → R9/R10 → R11 → R12.
