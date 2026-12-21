---
id: ADR-0011
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0011: Impermanence, restic y test de restore obligatorio

## Contexto

Se quiere un sistema reproducible que pueda reconstruirse desde cero y recuperarse de un desastre. El estado efímero sin persistencia declarada y los backups sin restore probado son las dos trampas habituales.

## Decisión

impermanence por host con `home.persistence` para el estado de usuario. Backups con restic (offsite) y un test de restore automatizado con runNixOSTest que compara checksums. sanoid en ZFS o snapper en btrfs según el host. `nix.gc` conserva generaciones de rollback. Documento de disaster recovery y clave age offline.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| borgbackup | Válida, pero se elige una por host para no duplicar. |
| Backup sin test de restore | No es un backup verificable. |
| Sin impermanence | El rollback arrastra estado sucio. |

## Consecuencias

**Positivas**: reconstrucción y recuperación verificables. 
**Negativas**: hay que declarar cada ruta persistente y mantener el test. 
**Riesgo**: GC que borra la generación de rollback.

## Evidencia y fuentes

[V] https://github.com/nix-community/impermanence · [V] https://nixos.org/manual/nixos/stable/options#opt-services.restic.backups · [C] https://age-encryption.org

## Seguimiento

TASK: escribir el documento de DR y probar un restore real.
