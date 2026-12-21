---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: []
---

# Convenciones de documentación

## 1. Estructura

- Carpetas numeradas por orden de lectura: `00-governance`, `01-architecture`,
  `02-decisions`, `03-blueprint`, `04-planning`, `05-research`.
- Nombres en kebab-case. Los ADR usan `ADR-NNNN-slug-corto.md`.
- Una carpeta por área; sin anidamiento profundo sin motivo.
- Las plantillas viven en `templates/`; las herramientas, en `tools/`.

## 2. Front matter obligatorio

Todo documento Markdown empieza con:


```yaml
---
status: draft        # draft | preliminary | proposed | accepted | approved | superseded
version: 0.1.0
updated: YYYY-MM-DD
owner: enerby
adr: []              # ADRs a los que este documento implementa o referencia
supersedes: []       # solo si reemplaza algo
---
```



Los ADR añaden `id`, `deciders` y `superseded_by`.

## 3. Identificadores

| Prefijo | Uso | Formato |
|---|---|---|
| ADR | Decisión de arquitectura | ADR-0001 |
| SPEC | Sección normativa de la especificación | SPEC-03.2 |
| REQ | Requisito | REQ-HM-004 |
| TASK | Tarea del plan de implementación | TASK-012 |
| OQ | Pregunta abierta | OQ-006 |
| RISK | Riesgo registrado | RISK-004 |

Los IDs son estables: no se reutilizan ni se renumeran.

## 4. Evidencia

Cada afirmación técnica se etiqueta:

- **[V] Verificado**: comprobado contra fuente primaria; URL obligatoria.
- **[C] Consenso**: documentación/ecosistema lo sostiene; sin contradicción conocida.
- **[O] Opinión**: preferencia de diseño del proyecto; se argumenta.
- **[?] No verificado**: pendiente; se registra como OQ si bloquea.

## 5. Fuente de verdad

Cada hecho vive en **un** documento propietario:

- Decisión → ADR (o registro si es reversible).
- Contrato estructural → Architecture Specification.
- Contexto y requisitos → Reference Architecture.
- Stack concreto y justificación → Matriz del stack.
- Qué se construye y cuándo → Roadmap / Implementation Plan.

En el resto se escribe: «ver ADR-0002» o «ver SPEC-04». Nunca se copia el
contenido.

## 6. Cambio atómico

Un commit que cambia una decisión debe incluir, en el mismo commit:

1. El ADR nuevo o actualizado (estado y `superseded_by` si aplica).
2. La entrada en el [registro](../02-decisions/README.md).
3. Las secciones de la Spec/Blueprint afectadas.
4. Las tareas del plan afectadas (añadir, reordenar o cerrar).
5. La pregunta abierta correspondiente cerrada o creada.
6. `updated` y `version` de cada documento tocado.

Checklist mínimo:

- [ ] ADR aprobado o registro actualizado.
- [ ] Sin referencias a IDs inexistentes.
- [ ] `bash docs/internal/tools/check-docs.sh` en verde.
- [ ] Enlaces relativos resueltos.
- [ ] Estado del documento coherente con su contenido.

## 7. Diagramas y código

- Diagramas en Mermaid dentro de Markdown (`mermaid`).
- Bloques de código con lenguaje (`nix`, `bash`, `yaml`).
- Los ejemplos de código deben ser evaluables o marcarse como pseudocódigo.

## 8. Revisión

Un documento `approved` solo cambia por ADR o por un *spec change* con
aprobación explícita. Los `draft` y `preliminary` cambian libremente, pero
siempre de forma atómica.

## 9. Definition of Done documental

- Front matter válido.
- Contenido sin contradicciones con otros documentos.
- Fuentes o etiquetas de evidencia.
- Enlaces y IDs resueltos.
- Changelog del área actualizado si aplica.
