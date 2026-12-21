---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0018]
---

# Workflow de desarrollo: orquestador, worktrees y loop dev›eval

## Roles

| Rol | Responsabilidad |
|---|---|
| **Orquestador (CEO)** | Coordina Issues, worktrees, bases y orden de integración; lanza subagentes; vigila `wt list --full`; decide promociones; nunca deja worktrees huérfanos. |
| **Desarrollador** | Implementa, escribe tests, ejecuta la suite, prueba de verdad, hace commit. Entrega diff, comandos, tests, riesgos y feedback. |
| **Evaluador** | Sesión nueva e independiente; recibe path del worktree y reporte del dev. Es adversarial: reproduce, rompe, busca fugas, valida criterios, revisa el diff. **No modifica la rama.** |

## Gestión de worktrees

El **único** gestor de worktrees es el orquestador. Los subagentes **nunca**
ejecutan `wt`, `git worktree`, `git switch` ni `git checkout`: operan dentro
del path asignado.

`bash
wt switch --create issue-<n>-<slug> --base develop   # crear
wt switch <rama>                                     # cambiar
wt switch -                                          # volver
wt list --full                                       # estado, CI, marcadores
wt merge develop                                     # integrar (squash+rebase+ff)
wt merge develop --no-squash                         # conservar commits
wt switch --create qa/<fecha> --base develop          # QA temporal
wt remove                                            # limpiar (-D para forzar)
`

- Rama permanente `main` (release) y `develop` (integración); `qa/*` temporal.
- Base: `develop`. Para Issues dependientes, `--base <rama-padre>` y rebase tras integrar.
- **Máximo 3 Issues activos** a la vez.
- Un Issue = un worktree = una rama = un loop dev›eval.

## Loop dev›eval

`mermaid
flowchart LR
  O[Orquestador] --> W[Worktree del Issue]
  W --> D[Desarrollador]
  D --> E[Evaluador adversarial]
  E -- fallos --> D
  E -- aprobado --> O
  O --> I[Integrar / QA]
`

1. El orquestador crea el worktree y asigna Issue.
2. El desarrollador implementa, testea y commitea.
3. El evaluador, en sesión nueva, recibe solo el path y el reporte. Devuelve veredicto + lista de fallos.
4. Se repite hasta aprobación o N iteraciones; si no converge, escala al orquestador.

## Modelos

| Rol | Modelo |
|---|---|
| Desarrollador | `subq/subq-savant-1.4#max` |
| Evaluador | `opencode/subq-savant-1.4-free#max` |
| Reranking / triaje | `subq/subq-snap-1.3` (vía `classify`) |

Los IDs se verifican con `opencode models` antes de lanzar (pueden cambiar).

## Integración y promoción

- Issue OK → `wt merge develop` (o PR → merge en GitHub → `wt remove`).
- QA/staging temporal desde `develop`; si pasa → merge a `main`.
- **Prohibido** mergear a `main` sin: suite completa verde, QA funcional en VM y `wt list` sin worktrees pendientes.

## Entrega del desarrollador

`markdown
- Diff:
- Comandos y salida:
- Tests:
- Riesgos:
- Feedback para el evaluador:
`


## SubQ Snap 1.3 como apoyo de decisión

Snap 1.3 es un **modelo de decisión**, no de chat. Se invoca con la herramienta
@@classify@@ y @@model: "subq/subq-snap-1.3"@@; devuelve probabilidades para
preguntas atómicas (predicate / choice / score), no razonamiento libre.

Reglas:

1. Se usa como **apoyo**, nunca como autoridad: ranking de opciones, triaje de
   Issues, enrutamiento a subagentes y criterios por llamada.
2. Una llamada = un input + varias preguntas atómicas; opciones fijas y
   exhaustivas; se registran probabilidades y confianza.
3. Si la probabilidad es < 0.6 o hay empate, decide el orquestador con evidencia.
4. Nunca sustituye tests ni verificación en VM.
5. Solo el orquestador invoca modelos de decisión; los subagentes reciben el
   resultado ya calculado (evita llamadas duplicadas).
6. Disponibilidad: @@tools.opencode.models({ type: "decision" })@@.
7. Pipeline dinámico de decisión: `openrouter/typesafe/jev-1.16` → si falla `opencode/jev-1.13-free` → si falla `subq/subq-snap-1.3`. Se intenta en orden y se registra qué modelo respondió.
