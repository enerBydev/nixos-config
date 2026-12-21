---
id: ADR-0017
status: accepted
version: 0.1.0
updated: 2026-12-21
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0017: Perfil de almacenamiento: btrfs, swap e hibernación

## Contexto

La VM usa btrfs con subvolúmenes `home`/`nix` y swap de 8.4G con `boot.resumeDevice` ya cableado, pero la hibernación nunca se probó ida y vuelta. Las auditorías detectaron que `/` monta el subvolumen top-level sin `subvol=`, GRUB apunta a `/dev/vda` y `fsIdentifier = "provided"` deja `grub.cfg` sin líneas `search`.

## Decisión

Perfil por host: btrfs con subvolúmenes explícitos (`root`, `home`, `nix`, `var` si aplica), swap dimensionada para hibernación (mínimo tamaño de RAM, hoy 3.8G) y `boot.resumeDevice` derivado de `config.swapDevices`, no escrito a mano. La hibernación es requisito en la PC diaria y opcional en servidores. GRUB usa UUID (nunca `/dev/vda`) y no se fija `fsIdentifier = "provided"` sin entender las consecuencias. Si hay LUKS, el swap se cifra y la hibernación se diseña con eso en cuenta.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| ext4 sin subvolúmenes | Sin snapshots rápidos ni rollback de estado. |
| Sin swap | No hay hibernación. |
| Swap fija a mano | Se desincroniza del hardware config (el UUID ya estaba duplicado). |
| Hibernación sin probar | Estado no verificado; no es una decisión, es una promesa. |

## Consecuencias

**Positivas**: rollback con snapshots, hibernación reproducible, menos duplicación de UUIDs.
**Negativas**: la hibernación con LUKS requiere más cuidado; hay que dimensionar swap por host.
**Riesgo**: firmware/TPM y resume mal configurado dejan el boot roto; se prueba en VM y con generaciones de rollback.

## Evidencia y fuentes

[V] `hardware-configuration.nix` (btrfs, swap) y auditorías #1-#5. [C] https://wiki.nixos.org/wiki/Hibernation (verificar en implementación).

## Seguimiento

OQ-024: prueba ida-vuelta de hibernación. TASK de migración de subvolúmenes.
