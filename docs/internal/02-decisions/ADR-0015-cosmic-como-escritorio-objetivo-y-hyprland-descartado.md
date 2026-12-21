---
id: ADR-0015
status: accepted
version: 0.1.0
updated: 2026-12-21
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0015: COSMIC como escritorio objetivo y Hyprland descartado

## Contexto

La configuración inicial de la VM ya usa COSMIC (`services.desktopManager.cosmic` y `services.displayManager.cosmic-greeter`). Hyprland apareció solo por la saga de videos de Adumh00man, no por necesidad del operador. Además, los servidores y nodos de malla no necesitan DE.

## Decisión

COSMIC es el único DE gráfico objetivo para PC diaria y workstation. Hyprland se descarta. Cada host declara si lleva DE o no: servidores y nodos de malla van sin DE. Un cambio de DE o de WM exige un ADR nuevo.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Hyprland | No es lo que el operador quiere; aporta complejidad de ricing. |
| GNOME/KDE | No hay requisito; COSMIC ya está probado en la VM. |
| Sin DE en todos los hosts | La PC diaria necesita escritorio. |

## Consecuencias

**Positivas**: menos superficie, COSMIC es Wayland nativo y ya funciona en la VM.
**Negativas**: COSMIC es joven; algunas opciones (keymap) se configuran fuera de `services.xserver.xkb`, que no aplica en Wayland.
**Riesgo**: cambios de COSMIC en nixpkgs 26.11; fijar el lock y probar en VM.

## Evidencia y fuentes

[V] `configuration.nix` habilita COSMIC. [V] Auditoría issue #5: evalúa sin errores en 26.11. [C] https://wiki.nixos.org/wiki/COSMIC

## Seguimiento

OQ-023 (keymap en COSMIC) y TASK de limpieza de xkb.
