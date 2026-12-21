---
id: ADR-0012
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0012: Estrategia de testing en tres niveles

## Contexto

Un flake grande puede evaluar y aun así romper al arrancar o al envolver un binario. Se necesita una pirámide de pruebas barata de mantener.

## Decisión

Nivel 1 (cada push): `nix flake check --all-systems --keep-going` + build del toplevel de cada host + smoke test de cada wrapper. 
Nivel 2 (CI/local): runNixOSTest para boot y login. 
Nivel 3 (evaluación fina): nix-unit para funciones y namaka para snapshots. Formato y lint: treefmt + statix + deadnix + nixfmt-rfc-style, con git-hooks. LSP: nixd.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Solo flake check | No detecta fallos de boot ni de wrapper. |
| Solo VM tests | Demasiado lento para cada push. |
| nix-unit como sustituto de VM | Niveles distintos, no alternativas. |

## Consecuencias

**Positivas**: detección temprana y barata, boot verificado. 
**Negativas**: las VM tests son lentas; se ejecutan en CI o local. 
**Riesgo**: tests que no prueban lo que dicen; se revisan con cada cambio de host.

## Evidencia y fuentes

[V] https://github.com/NixOS/nixpkgs/blob/master/doc/build-helpers/testers.chapter.md · [V] https://nix-community.github.io/nix-unit · [V] https://github.com/nix-community/namaka

## Seguimiento

Implementar en TASK de checks.
