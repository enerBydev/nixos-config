---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Architecture

Synaptic Dendritic Nix compone un sistema NixOS por capas, de abajo arriba:

`mermaid
flowchart BT
  HW[Hardware o VM] --> OS[NixOS]
  OS --> HM[Home Manager: usuario]
  OS --> SYS[Módulos de sistema]
  HM --> FEAT[Features y wrappers]
  SYS --> FEAT
  FEAT --> ATTR[Perfiles: desktop, workstation, server]
  ATTR --> HOST[Hosts]
`

## Piezas

- **flake-parts**: organiza el flake en módulos pequeños.
- **import-tree**: cada archivo `.nix` bajo `modules/` es un módulo; no se referencian rutas.
- **nix-wrapper-modules**: empaqueta programas con su configuración y dependencias.
- **Home Manager**: dotfiles y paquetes de usuario, integrado con el sistema.
- **sops-nix**: secretos cifrados en el repo y descifrados en el host.

## Hosts

| Host | Rol |
|---|---|
| enerbypc | PC diaria: gaming y ofimática. |
| enerbydev | PC diaria + workstation de desarrollo. |
| enerbywork | Workstation full dev, local o remota. |
| enerbyservice | VPS declarativo de servicios. |
| enerbyvm | Entorno de pruebas en VM. |

## Escritorio

COSMIC como entorno de escritorio en los hosts que lo necesitan; los servidores
pueden no tener entorno gráfico.
