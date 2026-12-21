---
id: ADR-0008
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0008: Despliegue push o pull según el host

## Contexto

Los hosts tienen alcanzabilidad distinta: PC local, LAN, servidor tras NAT y nodos de malla Zero-Trust. Un solo modelo de despliegue no sirve para todos.

## Decisión

Un modelo por host: `nixos-rebuild` para la PC diaria y fallback; Colmena en LAN/workstation; comin (pull) en cloud y malla; deploy-rs opcional donde se quiera rollback automático. Notificación de deploy con ntfy. Ventana de mantenimiento por rama/tag o gate de CI.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Push para todo | Requiere SSH entrante; no funciona tras NAT/Zero-Trust. |
| Pull para todo | Latencia y menos control; innecesario en LAN local. |
| Un solo orquestador | Ignora que la red es el factor decisivo. |

## Consecuencias

**Positivas**: cada host usa el modelo que su red permite. 
**Negativas**: dos modelos que documentar y probar. 
**Riesgo**: comin evalúa un checkout git; el flake debe estar commiteado y con lock válido.

## Evidencia y fuentes

[V] https://github.com/nix-community/colmena · [V] https://github.com/nlewo/comin · [V] https://serokell.io/blog/deploy-rs-nix

## Seguimiento

OQ-003: notificación exacta y ventana de mantenimiento.
