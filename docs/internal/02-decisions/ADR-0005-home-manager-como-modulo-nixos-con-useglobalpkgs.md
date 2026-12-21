---
id: ADR-0005
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0005: Home Manager como módulo NixOS con useGlobalPkgs

## Contexto

Se necesita configuración de usuario declarativa y atómica con el sistema. HM standalone usa su propia instancia de nixpkgs y un segundo switch, rompiendo la atomicidad del rollback.

## Decisión

En hosts NixOS, HM se integra con `home-manager.nixosModules.home-manager`, `useGlobalPkgs = true`, `useUserPackages = true` y `home-manager.inputs.nixpkgs.follows = "nixpkgs"`. Los módulos HM viven en `modules/home/`. HM standalone MAY existir solo para hosts no-NixOS o iteración de dotfiles.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| HM standalone en todos los hosts | Dos switches, dos cierres, rollback no atómico. |
| HM como flake-parts propio | No hay módulo oficial verificado; reinventa la integración. |
| Solo home.packages sin módulo | Menos control, peor gestión de dotfiles. |

## Consecuencias

**Positivas**: un cierre y un switch; una sola evaluación de nixpkgs; HM hereda overlays del sistema. 
**Negativas**: HM no ve unstable salvo que se le pase; `mutableUsers = false` exige cuidado con el secreto de contraseña.

## Evidencia y fuentes

[V] https://home-manager.dev/manual/unstable/options/nixos/home-manager.html · [V] https://nix-community.github.io/home-manager/nix-flakes/nixos.html

## Seguimiento

SPEC-07 y ADR-0006 (secreto de contraseña).
