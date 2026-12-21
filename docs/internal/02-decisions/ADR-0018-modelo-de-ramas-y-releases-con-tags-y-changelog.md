---
id: ADR-0018
status: accepted
version: 0.1.0
updated: 2026-12-21
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0018: Modelo de ramas y releases con tags y changelog

## Contexto

Se necesita un flujo CI/CD sobre GitHub Issues/PRs con ramas de trabajo, QA temporal, versión estable y changelog reproducible.

## Decisión

Modelo: `main` (stable, protegida, taggeada) ← `develop` (integración) ← `issue/<N>-slug` (una por Issue) ← subramas de tarea que mergean a la rama del Issue → rama `qa/<N>-slug` temporal para testear → `develop` → PR de release a `main`. Todo cambio nace de un Issue. Conventional Commits. `release-please` gestiona versión, tag y CHANGELOG en `main`; tras cada release se hace back-merge a `develop`. Las ramas deben ser cortas: el modelo main/develop añade ceremonia y solo se justifica por el requisito de QA explícito.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Trunk-based puro | Menos ceremonia, pero no da el QA intermedio que se pide. |
| GitFlow completo con hotfix/release branches | Demasiada maquinaria para un operador. |
| semantic-release | Automático, pero menos control del PR de release que release-please. |
| git-cliff manual | Bueno para changelog local, sin flujo de release en GitHub. |

## Consecuencias

**Positivas**: trazabilidad Issue→PR→QA→release, changelog automático, tags inmutables.
**Negativas**: dos ramas largas que sincronizar; riesgo de deriva si se olvida el back-merge.
**Riesgo**: conflictos en develop; regla de back-merge inmediato después de cada tag.

## Evidencia y fuentes

[O] Requisito del operador. [V] https://github.com/googleapis/release-please · https://docs.github.com/en/actions

## Seguimiento

Crear CONTRIBUTING.md, plantillas de Issue/PR y workflows (docs-check, flake-check, release-please).
