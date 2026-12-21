---
id: ADR-0004
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0004: Dos instancias de nixpkgs, sin follows entre ellas

## Contexto

Se necesitan paquetes recientes (kernel, algún driver, apps) sin arriesgar todo el sistema. La práctica común `nixpkgs-unstable.follows = nixpkgs` anula la segunda instancia y deja la allowlist vacía de sentido.

## Decisión

Dos instancias como máximo: `nixpkgs` (stable) y `nixpkgs-unstable`. Nunca `follows` entre ellas. Sistema, servidores y producción usan stable; unstable se limita a hojas allowlisteadas y devShells. Overlays allowlist, puros y documentados. `allowUnfree` por host con `allowUnfreePackages` exactos.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Solo stable | No cubre kernel/driver o apps recientes. |
| Solo unstable | Mayor riesgo de rotura en producción. |
| unstable.follows stable | Elimina la segunda instancia (contradice el objetivo). |
| Mezclar sin allowlist | Deriva no auditables. |

## Consecuencias

**Positivas**: control explícito de la superficie inestable, rollback acotado. **Negativas**: más evaluación y un lock más grande; exige disciplina. **Riesgo**: mezclar kernel y módulos de instancias distintas; se prohíbe.

## Evidencia y fuentes

[V] https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake · [C] https://github.com/NixOS/nixpkgs (manual del kernel)

## Seguimiento

OQ-001: versión exacta de stable al iniciar.
