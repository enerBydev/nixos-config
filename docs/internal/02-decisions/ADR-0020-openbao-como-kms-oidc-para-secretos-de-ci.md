---
id: ADR-0020
status: accepted
version: 0.1.0
updated: 2026-12-21
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0020: OpenBao como KMS/OIDC para secretos de CI

## Contexto

Se necesita un servicio gratuito, self-hosted y compatible con GitHub OIDC para
cifrar/descifrar secretos en CI, sin atarse a AWS o GCP KMS. Las alternativas
evaluadas fueron Infisical y OpenBao, además de mantener solo sops + age.

## Decisión

Se adopta **OpenBao** como KMS/OIDC de CI cuando `enerbyservice` exista,
manteniendo sops + age como formato de secretos en reposo. Infisical se descarta.
Mientras no haya OpenBao, la CI usa una clave age temporal.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Infisical | Servidor + PostgreSQL + Redis (~995 MB idle), funciones clave en edición enterprise y sin backend sops. |
| AWS/GCP KMS | No gratuitos de verdad y añaden dependencia de nube. |
| Solo sops + age | Sin OIDC: clave estática en CI. Se mantiene como formato en reposo, no como solución CI. |

## Consecuencias

**Positivas**: compatible con sops/Transit, módulo NixOS, ~20 MB idle, MPL-2.0 sin gating.

**Negativas**: requiere unseal tras reinicio y TLS; hay que operar y respaldar el servidor.

**Riesgo**: perder las claves de sellado/almacenamiento hace irrecuperables los secretos; se respalda con snapshot Raft y claves offline.

## Evidencia y fuentes

- Análisis cuantitativo: 05-research/infisical-vs-openbao.md (OpenBao 4.65 vs Infisical 3.15; Monte Carlo con 100% de victorias de OpenBao).
- https://openbao.org/docs/auth/jwt · https://openbao.org/docs/secrets/transit/
- nixpkgs: openbao 2.7.3 y services.openbao [V].

## Seguimiento

OQ-002. Implementación en la fase de servicios (R9), no antes.
