---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: []
---

# Reference Architecture

## 1. Propósito y alcance

Define **qué es** el sistema, **para quién** y **qué atributos de calidad** debe cumplir.
No prescribe cada herramienta (eso es la [matriz del stack](../03-blueprint/stack-matrix.md))
ni cada opción (eso es la [especificación](architecture-specification.md)).

Alcance: configuración NixOS personal y reproducible para múltiples hosts,
incluyendo una malla Zero-Trust, con Home Manager y wrappers declarativos.

## 2. Stakeholders

| Actor | Necesidad |
|---|---|
| Operador (enerby) | Un solo repo para todos los hosts; cambios predecibles y reversibles. |
| Usuarios de los hosts | Sistema estable, login fiable, secretos disponibles. |
| Servicios (Grafana, Prometheus, etc.) | Configuración declarativa y observable. |
| Máquinas de la malla | Identidad, secretos y despliegue sin exponer SSH entrante. |

## 3. Tipología de hosts

| Perfil | Ejemplos | Requisitos dominantes | Despliegue |
|---|---|---|---|
| Daily PC | laptop/desktop personal | Desktop, HM rico, impermanence, rollback rápido | push local |
| Workstation | máquina de desarrollo | Devshells, builders, GPU, HM | push local/LAN |
| Workstation remota | acceso remoto | Headless, SSH/WireGuard, HM | push o pull |
| Servidor local | NAS, hypervisor | Servicios, backups, observabilidad | push LAN |
| Servidor cloud | VPS | Mínimo, firewall, pull deploy | pull (comin) |
| Nodo de malla | cualquier host unido | Headscale/tailscale, secretos por host | según alcance |

## 4. Contexto del sistema

```mermaid
flowchart TB
  subgraph Control["Plano de control"]
    Git[(Git repo)]
    CI[CI / caché binaria]
    Secrets[sops + age / KMS]
  end
  subgraph Hosts["Hosts NixOS / darwin / WSL"]
    Daily[Daily PC]
    WS[Workstation]
    Srv[Servidor local]
    VPS[Servidor cloud]
  end
  subgraph Mesh["Zero-Trust mesh"]
    HS[Headscale]
    TS[tailscale clients]
  end
  Git --> CI
  CI --> Daily & WS & Srv & VPS
  Secrets --> Daily & WS & Srv & VPS
  Daily & WS & Srv & VPS --> TS
  HS --> TS
```

## 5. Vista lógica por capas

```mermaid
flowchart BT
  HW[Hardware / VM / Cloud] --> OS[NixOS system]
  OS --> HM[Home Manager user layer]
  HM --> FEAT[Features y wrappers]
  OS --> SYS[System modules]
  FEAT --> ATTR[Attributes / perfiles]
  SYS --> ATTR
  ATTR --> HOST[Hosts]
  HOST --> OUT[Flake outputs]
  OUT --> DEPLOY[Despliegue / caché / observabilidad]
```

Regla de dependencia: **las flechas solo apuntan hacia abajo**. Un feature no conoce
un host; un host sí conoce atributos; un atributo conoce features y system modules.

## 6. Atributos de calidad

| Atributo | Escenario de aceptación |
|---|---|
| Modularidad | Añadir un host no requiere editar hosts existentes. |
| Reproducibilidad | `nix flake check --all-systems` y build de todos los hosts en CI. |
| Pureza | Ningún output depende de `--impure` ni de rutas fuera de git. |
| Atomicidad | NixOS + HM forman un único cierre y un solo switch. |
| Reversibilidad | Toda generación es rollbackable; el lockfile fija el mundo. |
| Seguridad | Secretos fuera del store en claro; SSH endurecido; firewall activo. |
| Portabilidad | Un host cloud, uno local y uno daily comparten los mismos contratos. |
| Observabilidad | Métricas, logs y alertas declarados como código. |
| Recuperabilidad | Backup con test de restore automatizado y DR documentado. |
| Mantenibilidad | Un cambio de decisión toca un ADR + secciones referenciadas, no 20 archivos. |

## 7. Restricciones y supuestos

- Un solo operador; no hay requisitos multi-tenant.
- NixOS como base en servidores; WSL y `system-manager` son casos límite.
- El hardware config se versiona por host; si el repo es público, se cifra.
- La malla puede no tener IP pública (NAT), lo que condiciona el despliegue push.
- No se busca contribuir a nixpkgs (fuera de alcance).

## 8. Interfaces del sistema

| Interfaz | Dirección | Contrato |
|---|---|---|
| Flake outputs | consumidores | `nixosConfigurations`, `nixosModules`, `homeModules`, `wrappers`, `packages`, `checks`, `devShells`, `formatter` |
| Secretos | host ↔ repo | sops-nix descifra en activation; claves fuera del repo. |
| Caché | hosts ↔ Attic | `substituters` + `trusted-public-keys`. |
| Despliegue | controlador/host ↔ host | push (SSH) o pull (git). |
| Observabilidad | servicios ↔ stack | Prometheus/Loki/Alloy/Alertmanager. |
| Red | host ↔ malla | Headscale + cliente tailscale / WireGuard. |

## 9. Riesgos de arquitectura

Ver [RISK en el blueprint](../03-blueprint/technical-blueprint.md#riesgos) y
[preguntas abiertas](../04-planning/open-questions.md).

## 10. Decisiones relacionadas

Ver el [registro de ADRs](../02-decisions/README.md).
