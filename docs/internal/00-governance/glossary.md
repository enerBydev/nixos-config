---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: []
---

# Glosario

| Término | Definición |
|---|---|
| **Dendritic pattern** | Patrón donde cada archivo `.nix` del árbol es un módulo flake-parts, importado automáticamente sin referenciar rutas individuales. |
| **flake-parts module** | Módulo Nix que estructura el flake (opciones `perSystem`, `flake.*`, `imports`). |
| **import-tree** | Cargador que importa recursivamente todos los módulos de un directorio como una sola expresión. |
| **Host** | Máquina concreta (PC diaria, workstation, servidor, cloud) con su configuración de NixOS. |
| **Attribute (attr)** | Perfil o propósito que agrupa módulos (desktop, laptop, server, gaming). Actúa como *matching list*. |
| **Feature** | Capacidad orientada al usuario o app (zsh, hyprland, sops) con su configuración y sidecars. |
| **System module** | Módulo a nivel de sistema operativo (core, networking, audio, theming). |
| **Wrapper module** | Módulo de nix-wrapper-modules que empaqueta un programa con flags, entorno y ficheros, produciendo un paquete Nix. |
| **Instancia de nixpkgs** | Una evaluación concreta de nixpkgs (stable, unstable como allowlist). |
| **Allowlist** | Conjunto explícito y limitado de paquetes que pueden venir de una instancia distinta a la principal. |
| **Matching list** | Módulo que solo agrupa imports de otros módulos. |
| **Closure (cierre)** | Conjunto completo de derivaciones que el sistema referencia. |
| **Generación** | Entrada de rollback del sistema en NixOS. |
| **Pureza** | Capacidad de evaluar el flake sin `--impure` ni rutas fuera del árbol de git. |
| **ADR** | Architecture Decision Record: registro inmutable del porqué de una decisión. |
| **OQ** | Open Question: decisión pendiente con criterio de cierre. |
| **HM** | Home Manager. |
| **NWM / wlib** | nix-wrapper-modules y su librería. |
| **Zero-Trust mesh** | Red donde ningún nodo es de confianza por defecto; aquí: Headscale + WireGuard/tailscale. |
| **Pull deployment** | El host consulta git y despliega (comin). |
| **Push deployment** | Un controlador despliega por SSH (Colmena, nixos-rebuild). |
| **Attic** | Servidor de caché binaria Nix self-hosted. |
