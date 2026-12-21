---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: []
---

# Proceso de decisión

## Clases de decisión

| Clase | Ejemplos | Registro exigido |
|---|---|---|
| Irreversible / costosa | loader de módulos, HM como módulo, sistema de secretos, despliegue push/pull | ADR obligatorio |
| Reversible con esfuerzo | caché binaria, DNS as code, stack de observabilidad | ADR o registro con justificación |
| Táctica | nombre de un módulo, flag de un wrapper | Nota en la tarea |

## Ciclo de vida de un ADR


````mermaid
stateDiagram-v2
  [*] --> Proposed
  Proposed --> Accepted: revisión y aprobación
  Proposed --> Rejected: se conserva el porqué
  Accepted --> Superseded: nueva decisión
  Accepted --> Deprecated: deja de aplicar
  Rejected --> [*]
````


Estados permitidos en front matter: `proposed`, `accepted`, `rejected`,
`superseded`, `deprecated`.

## Reglas

1. Un ADR = una decisión. Si aparecen dos, se parten.
2. Los ADR no se editan para cambiar la decisión: se crea otro y se marca el
   anterior como `superseded` con `superseded_by`.
3. El registro `02-decisions/README.md` es la vista índice; el ADR es la
   fuente de verdad.
4. Toda decisión pendiente se anota como OQ con criterio de cierre.
5. Si la evidencia es insuficiente, el ADR queda `proposed` con una sección
   «Evidencia pendiente», no se inventa un veredicto.

## Plantilla y revisión

Usa `templates/ADR-template.md`. Revisión mínima: consistencia con la
Spec, impacto en hosts y en el plan, y fuentes.
