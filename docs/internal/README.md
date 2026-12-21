---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
---

# Synaptic Dendritic Nix

Documentación de arquitectura, decisiones y planificación para un NixOS
totalmente modular basado en el patrón dendritic (flake-parts + import-tree),
con Home Manager, nix-wrapper-modules, sops-nix y una malla Zero-Trust.

Este directorio es la **fuente de verdad** del proyecto. Ninguna decisión se
implementa sin estar documentada aquí, y ningún cambio atómico se considera
terminado sin actualizar la documentación afectada.

## Principios

1. **Docs-as-code.** La documentación vive en git, se revisa en PRs y se versiona
   junto al código.
2. **Una fuente de verdad por hecho.** Cada decisión vive en un solo documento
   (ADR, spec o plan) y el resto la referencia por ID; nunca se duplica.
3. **ADR-first.** Toda decisión con impacto arquitectónico se registra antes de
   implementarse.
4. **Cambios atómicos.** Un cambio = una decisión o tarea + todas sus
   consecuencias documentales actualizadas en el mismo commit.
5. **Evidencia, no memoria.** Cada afirmación técnica lleva fuente o etiqueta de
   evidencia: [V] verificado, [C] consenso, [O] opinión, [?] no verificado.
6. **Idioma.** Prosa en español; identificadores, opciones y código en inglés.

## Mapa de documentos

| Área | Documento | Estado |
|---|---|---|
| Gobernanza | [Convenciones](00-governance/documentation-conventions.md) | Draft |
| Gobernanza | [Proceso de decisión](00-governance/decision-process.md) | Draft |
| Gobernanza | [Glosario](00-governance/glossary.md) | Draft |
| Arquitectura | [Reference Architecture](01-architecture/reference-architecture.md) | Draft |
| Arquitectura | [Architecture Specification](01-architecture/architecture-specification.md) | Preliminary |
| Arquitectura | [Diseño del árbol de directorios](01-architecture/directory-tree-design.md) | Draft |
| Decisiones | [Registro de ADRs](02-decisions/README.md) | Living |
| Blueprint | [Blueprint técnico](03-blueprint/technical-blueprint.md) | Preliminary |
| Blueprint | [Matriz del stack](03-blueprint/stack-matrix.md) | Living |
| Planificación | [Roadmap](04-planning/roadmap.md) | Draft |
| Planificación | [Plan de implementación](04-planning/implementation-plan.md) | Draft |
| Planificación | [Preguntas abiertas](04-planning/open-questions.md) | Living |
| Investigación | [Método y fuentes](05-research/research-notes-and-sources.md) | Living |

## Leyenda de estados

| Estado | Significado |
|---|---|
| Draft | En redacción; puede cambiar sin ADR. |
| Preliminary | Aprobable como base de trabajo, pero sujeta a revisión. |
| Approved | Congelado; todo cambio requiere ADR o spec change. |
| Proposed | ADR propuesto, aún no aceptado. |
| Accepted | Decisión vigente. |
| Rejected | Alternativa evaluada y descartada (se conserva el porqué). |
| Superseded | Reemplazada por otra decisión (enlace obligatorio). |
| Pending research | Bloqueada a la espera de verificación. |

## Flujo de cambio

`mermaid
flowchart LR
  A[Necesidad o hallazgo] --> B{¿Impacta arquitectura?}
  B -- Sí --> C[ADR: Proposed]
  B -- No --> D[Tarea / registro]
  C --> E[Revisión]
  E --> F{¿Aceptado?}
  F -- No --> G[ADR: Rejected]
  F -- Sí --> H[Actualizar Spec, Blueprint, Plan]
  H --> I[Implementar]
  I --> J[Verificar]
  J --> K[Actualizar estado y changelog]
`

## Cómo empezar

1. Lee este README y el [glosario](00-governance/glossary.md).
2. Revisa [Reference Architecture](01-architecture/reference-architecture.md).
3. Antes de tocar algo, consulta el [registro de ADRs](02-decisions/README.md) y
   las [preguntas abiertas](04-planning/open-questions.md).
4. Si propones un cambio, usa las plantillas de `templates/`.

## Verificación

`bash
bash docs/internal/tools/check-docs.sh
`

Valida front matter, IDs de ADR duplicados o inexistentes, enlaces relativos
rotos y referencias cruzadas.
