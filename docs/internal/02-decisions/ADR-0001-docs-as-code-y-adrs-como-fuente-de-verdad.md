---
id: ADR-0001
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0001: Docs-as-code y ADRs como fuente de verdad

## Contexto

El proyecto acumula muchas decisiones interdependientes (loader, Home Manager, secretos, despliegue, caché) y un solo operador. Sin un registro duradero se pierde el porqué y se repiten discusiones ya cerradas.

## Decisión

Se adopta docs-as-code: todo cambio arquitectónico se documenta antes de implementarse, en este repo, con ADRs para decisiones y documentos vivos para Spec, Blueprint y Plan. Un cambio atómico incluye código y documentación en el mismo commit.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Notas sueltas o wiki externa | No se versiona con el código ni permite revisión atómica. |
| Solo comentarios en el código | Se pierden las alternativas rechazadas y el contexto. |
| Documentación generada al final | Llega tarde y describe, no decide. |

## Consecuencias

**Positivas**: decisiones trazables, onboarding rápido, cambios revisables.
**Negativas**: disciplina adicional en cada cambio.

## Evidencia y fuentes

[O] Política del proyecto. [C] El formato ADR (Nygard) es un estándar de la industria.

## Seguimiento

Plantillas en `templates/`. Verificación con `tools/check-docs.sh`.
