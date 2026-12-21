---
id: ADR-0007
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0007: Attic como caché binaria principal

## Contexto

CI y hosts necesitan reutilizar builds. Opciones: Attic, Cachix o harmonia. Magic Nix Cache está descontinuado y su free tier terminó en 2025.

## Decisión

Attic self-hosted como caché principal (S3, multi-tenant, GC LRU). Cachix MAY usarse si no se quiere operar. harmonia MAY usarse como caché de solo lectura. Magic Nix Cache se descarta. Los hosts y `nixos-anywhere` confían en la clave pública de la caché vía `substituters` y `trusted-public-keys`.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Cachix | Dependencia externa y coste; válida como alternativa gestionada. |
| harmonia | Solo lectura; GC propio no verificado. |
| Magic Nix Cache | Descontinuado. |
| Attic (elegido) | Control total, S3 y retención integrada. |

## Consecuencias

**Positivas**: builds compartidos, GC y retención declarables. 
**Negativas**: hay que operar, respaldar y proteger el servidor de caché. 
**Riesgo**: una caché comprometida puede servir binarios maliciosos; se limita a la clave propia.

## Evidencia y fuentes

[V] https://docs.attic.rs/tutorial.html · [V] https://discourse.nixos.org/t/end-of-life-for-the-free-tier-of-the-magic-nix-cache/59306

## Seguimiento

TASK de despliegue de Attic y backup de su almacenamiento.
