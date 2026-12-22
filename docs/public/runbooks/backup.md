---
status: draft
version: 0.1.0
updated: 2026-12-22
owner: enerby
---

# Runbook: backups restic

> **Estado:** [Hoy] el backup y el restore están probados en la VM de tests
> (`vm-enerbyvm`). El repositorio offsite de producción y la impermanencia
> siguen [previstos, no probados] (ADR-0011).

## Qué hace el módulo

`modules/system/backup/default.nix` expone `flake.nixosModules.backup`:

| Opción | Default | Descripción |
|---|---|---|
| `my.backup.restic.enable` | `false` | Activa el job diario. |
| `my.backup.restic.repository` | `/var/backup/restic` | Repositorio restic. |
| `my.backup.restic.passwordFile` | `/var/lib/restic/password` | Archivo con la contraseña. |
| `my.backup.restic.paths` | `[]` | Rutas a respaldar. |

Con `enable = true` define `services.restic.backups.daily` con
`initialize = true`, prune y un timer `OnCalendar = "daily"` con
`Persistent = true` (recupera la ejecución perdida al arrancar).

## Repositorio

- Producción (previsto): `<repo>` offsite, nunca en el mismo disco que los
  datos. Por defecto `/var/backup/restic` solo sirve para QA/local.
- QA en `enerbyvm`: `/var/backup/restic-qa`, en el disco de la VM.

## Contraseña

- Producción: en `/var/lib/restic/password` desplegado por sops-nix, con
  permisos `0600` y custodia offline de la copia (ADR-0006).
- QA en `enerbyvm`: `/var/lib/restic/qa-password`, creado por tmpfiles con la
  contraseña fija `qa-restic-password`. **Es solo de QA, nunca de producción.**

## Retención

Cada ejecución diaria hace prune con:

```
--keep-daily 7 --keep-weekly 4
```

Como máximo se conservan 7 snapshots diarios y 4 semanales. El repositorio se
inicializa solo la primera vez (`initialize = true`).

## Restore

```bash
# Listar snapshots y comprobar el repo
restic -r <repo> --password-file <passwordFile> snapshots
restic -r <repo> --password-file <passwordFile> check

# Restaurar el último snapshot a un directorio temporal
mkdir -p /tmp/restore
restic -r <repo> --password-file <passwordFile> restore latest --target /tmp/restore

# Comparar checksums antes de dar el restore por bueno
sha256sum /var/lib/backup-test/known.txt /tmp/restore/var/lib/backup-test/known.txt
```

No restaura `/nix`: eso se reconstruye desde el repo git y `flake.lock`
(ver [disaster recovery](disaster-recovery.md)).

## Backup de Grafana

`modules/features/monitoring/backup.nix` define `grafana-backup.service`
(oneshot) y su timer diario: un snapshot SQLite consistente de la base de
Grafana en `/var/backup/grafana/grafana-<fecha>.db`, con retención de 7 días.

Ese directorio está en `my.backup.restic.paths` de `enerbyvm`, así que restic
lo copia al repositorio: el backup de Grafana no queda solo en el disco local.
El orden entre unidades está garantizado porque
`restic-backups-daily.service` declara `wants` + `after` sobre
`grafana-backup.service`: restic arranca el backup de Grafana si no corrió y
espera a que termine antes de copiar.

Para verificar el orden en un sistema desplegado:

```bash
systemctl show restic-backups-daily -p After -p Wants | grep grafana-backup
```

## Test de restore (QA)

`modules/checks/vm-tests.nix` crea `/var/lib/backup-test/known.txt` (contenido
`contenido-de-prueba-qa`) y lo incluye en `paths`. El test:

1. espera el timer `restic-backups-daily.timer` y comprueba que el servicio se
   ordena tras `grafana-backup.service`,
2. ejecuta `systemctl start restic-backups-daily`,
3. lista los snapshots,
4. restaura a `/tmp/restore` y compara el `sha256` con el original,
5. comprueba que el snapshot `grafana-*.db` también se restauró y que
   `PRAGMA integrity_check` devuelve `ok` (SQLite válido).

```bash
nix build .#checks.x86_64-linux.vm-enerbyvm.driver
./result/bin/nixos-test-driver -o /tmp/opencode/vm-backup-out
```

Necesita `/dev/kvm` accesible por el usuario.

## Impermanencia

`modules/system/impermanence/default.nix` (`flake.nixosModules.impermanence`)
declara `my.impermanence.enable` (`false` por defecto) e importa el módulo
NixOS de impermanence. Al activarlo define `environment.persistence."/persist"`
con el estado que debe sobrevivir: logs, claves de host SSH,
`/var/lib/nixos`, restic, sops-nix, Attic (token y servidor), Grafana, Loki,
ntfy, `/var/backup` y los datos de usuario de `enerby` (`.ssh`,
`.config/sops`, `.local/share` y documentos). `/home` y `/nix` viven en
subvolúmenes propios y no se persisten completos.

Está activo en `enerbyvm`, cuyo subvolumen `/persist` ya existe.
`_hardware-configuration.nix` declara `fileSystems."/persist"` con el UUID de
la raíz, `subvol=persist` y `neededForBoot = true`: se monta en stage 1 antes
de los bind mounts. `/home` también es `neededForBoot` porque impermanence
monta allí los datos de usuario.

> **machine-id no se persiste.** `/etc/machine-id` ya existe al arrancar y el
> bind mount de archivo de impermanence falla con `A file already exists at
> /etc/machine-id!`; systemd la regenera si falta. `networking.hostId` no la
> fija (escribe `/etc/hostid`, el host ID de ZFS). Si se necesita una identidad
> estable, fijarla con `environment.etc.machine-id` y verificarla en la VM.

> **Pendiente: wipe/rollback del root.** Hoy impermanence solo aporta los bind
> mounts del estado declarado; el root no se borra ni se reinicia a un snapshot
> en cada arranque (la raíz de la VM monta el subvolumen btrfs superior, que no
> se puede eliminar sin reinstalar). Hasta que exista ese wipe, lo no declarado
> sigue en el root y sobrevive a los reinicios: no dar por hecho que el sistema
> ya es efímero.
