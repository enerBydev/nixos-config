---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0018]
---

# Sistema de Issues

Un Issue es la **unidad atómica de trabajo**: una decisión o un cambio con
contexto, alcance, criterios de aceptación verificables, tests y evidencia.
El conjunto de Issues es el roadmap ejecutable del proyecto.

## Ciclo de vida

`mermaid
stateDiagram-v2
  [*] --> backlog
  backlog --> ready: refinado y sin bloqueos
  ready --> in_progress: worktree creado
  in_progress --> dev_eval: loop desarrollador/evaluador
  dev_eval --> in_progress: fallos devueltos
  dev_eval --> qa: aprobado
  qa --> in_progress: bugs
  qa --> develop: QA verde e integrado
  develop --> main: release probado
  main --> [*]
`

Los estados se reflejan con etiquetas `state/*`.

## Etiquetas

| Familia | Valores |
|---|---|
| `area/*` | governance, core, hosts, hm, wrappers, secrets, ci, testing, deploy, observability, network, containers, storage, docs |
| `type/*` | epic, feat, fix, chore, docs, test, ci, research |
| `priority/*` | p0, p1, p2, p3 |
| `state/*` | backlog, ready, in-progress, dev-eval, qa, develop, main |

## Criterios de Ready

- [ ] Contexto y alcance claros.
- [ ] Dependencias resueltas o declaradas (`Depends on #N`).
- [ ] Criterios de aceptación verificables.
- [ ] Tests o evidencia definidos.
- [ ] Fase del roadmap asignada.

## Criterios de Done

- [ ] Rama integrada (wt merge o PR).
- [ ] Tests verdes.
- [ ] Evidencia adjunta: comandos, salida, diff.
- [ ] Documentación actualizada (ADR/Spec/Plan).
- [ ] Cero worktrees pendientes del Issue.

## Plantilla de Issue

`markdown
## Contexto
## Alcance
## Criterios de aceptación
- [ ]
## Tests / evidencia
- [ ]
## Dependencias
Depends on #N
## Fase
R0..R12
`

## Evidencia

Cada cierre de Issue adjunta: comando ejecutado, salida relevante, y diff o
enlace al commit. Sin evidencia no se marca Done.

## Backlog

El backlog mcanónico es
[issue-backlog.json](issue-backlog.json) y se materializa con
`docs/internal/tools/create_issues.py` (dry-run por defecto).

`bash
python3 docs/internal/tools/create_issues.py            # plan
python3 docs/internal/tools/create_issues.py --apply    # crea labels, milestones e issues
`


## Estimación de tamaño (2026-12-21)

| Fuente | Resultado |
|---|---|
| SubQ Savant 1.4 (segunda opinión) | 82 mín · 120 probable · 165 máx |
| SubQ Snap 1.3 (modelo de decisión) | 82% para 120-149; 89% para "epics + hijos R0-R2" |
| Triangulación propia | 100-140, probable ~120 |

**Número de planificación: ~130 Issues ejecutables** (no es un compromiso; se recalcula al cerrar cada fase). Los 36 epics son la capa de dirección; los hijos se crean just-in-time.

## Estado de creación (2026-12-21)

Los 36 epics fueron creados en GitHub (`enerBydev/nixos-config`). El mapa
`SDN-xxx -> #número` está en [issue-number-map.json](issue-number-map.json).
Los Issues #1-#5 previos siguen abiertos: Snap 1.3 recomienda (95.9%) mantener #5
como épica y cerrar #1-#4 como duplicados, pendiente de confirmación del operador.
