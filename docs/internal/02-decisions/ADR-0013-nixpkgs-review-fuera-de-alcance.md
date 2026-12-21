---
id: ADR-0013
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0013: nixpkgs-review fuera de alcance

## Contexto

nixpkgs-review solo tiene sentido si se contribuye a nixpkgs. Este proyecto configura sistemas propios y no modifica nixpkgs.

## Decisión

No se adopta nixpkgs-review ni se documenta como herramienta del proyecto. Si en el futuro se contribuye a nixpkgs, se evaluará en un ADR nuevo.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Incluirlo por completitud | Herramienta sin uso real; añade ruido. |

## Consecuencias

**Positivas**: menos superficie y documentación más honesta. **Negativas**: ninguna mientras no haya contribución aguas arriba.

## Evidencia y fuentes

[V] https://github.com/nix-community/nixpkgs-review

## Seguimiento

Ninguno.
