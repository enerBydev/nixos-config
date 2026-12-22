---
status: draft
version: 0.1.0
updated: 2026-12-22
owner: enerby
adr: []
---

# Auditoría documental 2026-12

Alcance: todo `docs/internal` y `docs/public` en el worktree del issue #26,
antes de este cambio. Método: recorrido con `find`, referencias `ADR-\d{4}` y
enlaces Markdown contados por script, y `bash docs/internal/tools/check-docs.sh`
como verificación.

**Línea base de check-docs:** `OK: 63 documentos, 20 ADRs, sin errores.`

## 1. Resumen

| Área | Total | Hallazgo |
|---|---|---|
| ADRs | 20 | 0 sin referencias fuera del índice; 2 con una sola referencia |
| OQs | 24 | 6 cerradas explícitas, 9 decididas, 2 respondidas, 1 documentada, 1 parcial, 5 abiertas |
| Fechas `updated` | 63 docs | 26 con 2026-12-20 (14 ADRs + 12 no-ADR); ninguno sin fecha |
| Enlaces internos | 63 docs | 0 rotos según check-docs; 10 docs sin enlaces entrantes |

## 2. ADRs

Ningún ADR queda huérfano: los 20 aparecen al menos una vez fuera de su propio
archivo y del índice `02-decisions/README.md`. El mínimo es 1:

| ADR | Única referencia fuera del índice | Acción |
|---|---|---|
| ADR-0013 (nixpkgs-review fuera de alcance) | `03-blueprint/stack-matrix.md` | Enlazarlo desde la guía de contribución o el plan si se toca el tema (P3). |
| ADR-0014 (adoptar enebydev/nixos-config) | `04-planning/issue-triage.md` | Enlazarlo desde `README.md` o el roadmap (P3). |

El resto tiene 2 o más referencias. ADR-0009 está `superseded` y correctamente
enlazado desde ADR-0019. No se detectaron IDs duplicados ni referencias a ADRs
inexistentes.

## 3. Preguntas abiertas

`open-questions.md` no tiene columna de estado: el estado vive en el texto de la
columna Respuesta. Clasificando ese texto:

| Estado | IDs | Observación |
|---|---|---|
| Cerrada explícita | OQ-001, 015, 019, 020, 021, 022 | Con fecha y evidencia. |
| Decidida | OQ-002, 003, 007, 008, 009, 011, 016, 017, 018 | Hay decisión (varias con ADR) pero la fila no dice "cerrada". |
| Respondida | OQ-010, 012 | Inventario de flota. |
| Documentada | OQ-004 | Matrix no se despliega; sin ADR. |
| Parcial | OQ-023 | Documentada; falta la prueba gráfica en la VM. |
| Abierta | OQ-005, 006, 013, 014, 024 | Sin decisión registrada. |

Acciones concretas sobre las abiertas:

| OQ | Qué falta | Acción |
|---|---|---|
| OQ-005 | ¿Se cifra el hardware config si el repo es público? | Hoy el repo es privado: registrar esa premisa y una condición de revisión si cambia la visibilidad. |
| OQ-006 | Procedimiento TPM2 + LUKS | Runbook probado; requiere hardware/VM con TPM. Dejarla bloqueada explícitamente hasta entonces. |
| OQ-013 | Allowlist de unstable | Definir la lista inicial por host o cerrarla como política "por host". |
| OQ-014 | Retención de backups y generaciones | Ya hay valores en código (restic 7 diarios/4 semanales; GC 30 días): llevarlos a una política escrita y cerrar. |
| OQ-024 | Hibernación ida-vuelta | Probar en VM y hardware; sin swap/resume verificados no se cierra. |

P1: añadir una columna `Estado` (`abierta` / `decidida` / `cerrada`) y cerrar
formalmente las 9 decididas. Hoy dos lectores pueden leer estados distintos del
mismo archivo.

## 4. Documentos con fecha anterior a 2026-12-21

26 documentos siguen con `updated: 2026-12-20`:

| Grupo | Cantidad | Acción |
|---|---|---|
| ADRs 0001–0014 | 14 | Ninguna: un ADR es un registro histórico; su fecha no se actualiza salvo supersesión. |
| Gobernanza, arquitectura, blueprint, planificación, investigación y README interno | 12 | Revisar contenido al tocarlos; actualizar `updated` solo si cambian. Una fecha vieja es una señal, no un error. |

Ningún documento de `docs/` carece de `updated`.

## 5. Enlaces internos

`check-docs.sh` valida que cada enlace relativo exista: 0 rotos. Además se
contaron enlaces entrantes desde cualquier `.md` del repo. Sin enlaces
entrantes:

| Documento | Por qué |
|---|---|
| `04-planning/development-workflow.md`, `issue-system.md`, `issue-triage.md` | No figuran en el mapa del `README.md` interno. |
| `05-research/infisical-vs-openbao.md`, `secret-management-options.md`, `version-inventory.md` | Ídem; los cita texto pero no hay enlace. |
| `templates/ADR-template.md`, `templates/change-request-template.md` | Solo se mencionan por convención, sin enlace. |
| `internal/README.md` y `public/README.md` | Son índices; es esperable que nada los enlace. |

Acción (P2): completar el mapa de documentos del `README.md` interno y enlazar
las plantillas desde `documentation-conventions.md`.

Límite conocido: `check_docs.py` comprueba rutas, no anchors (`#seccion`) ni
enlaces dentro de HTML o mermaid. Extenderlo para validar anchors es opcional
(P3).

## 6. Acciones priorizadas

- **P0 (fuera de la documentación, ya reflejado en el runbook DR):** no hay
  copia offline de claves age ni del password restic, y no hay repo restic
  offsite. Ver [disaster recovery](../../public/runbooks/disaster-recovery.md).
- **P1:** normalizar el estado de las OQs y cerrar las 9 decididas.
- **P1:** decidir o bloquear explícitamente OQ-005/006/013/014/024.
- **P2:** completar el mapa de documentos del README interno.
- **P3:** enlazar ADR-0013 y ADR-0014 desde otro documento.
- **P3:** revisar los 12 documentos no-ADR con fecha 2026-12-20 al tocarlos.

## 7. Verificación

```bash
bash docs/internal/tools/check-docs.sh
# OK: 64 documentos, 20 ADRs, sin errores.  (tras este cambio)
```