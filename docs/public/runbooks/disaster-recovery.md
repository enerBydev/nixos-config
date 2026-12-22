---
status: draft
version: 0.2.0
updated: 2026-12-22
owner: enerby
adr: [ADR-0006, ADR-0011]
---

# Runbook: disaster recovery

> **Estado:** [Hoy] la reconstrucción del sistema desde el repo está probada en
> la VM de tests y el backup/restore de restic está probado **solo** en esa VM.
> La reinstalación con nixos-anywhere + disko, el restore de un repositorio
> offsite y los simulacros destructivos están **[Documentado, no ejecutado]**.
>
> Este runbook decide **qué hacer en un desastre**. No duplica los otros:
> custodia y restauración de claves en [Key custody](key-custody.md), detalles
> del repositorio restic en [Backup](backup.md), rollback local en
> [Rollback](rollback.md) e instalación en [Install host](install-host.md).

## 1. Alcance

DR es perder el disco, el host completo, `/persist` o las claves: no un deploy
roto (para eso, rollback). La regla del proyecto es que `/nix` no se restaura:
se reconstruye desde el repo git + `flake.lock`. Lo que sí requiere backup son
los datos y el estado persistente.

## 2. Lo irrecuperable sin claves

Git solo guarda **ciphertext**: sin una clave age válida no se recupera ningún
secreto, aunque el repo esté intacto.

| Elemento | Dónde vive | Sin él se pierde | Copia hoy |
|---|---|---|---|
| age de host | `/var/lib/sops-nix/age.key` (en `/persist`) | Descifrar los secretos del host: contraseña de `enerby`, password de restic de producción, token de Attic… | Solo en el mismo disco; sin copia offline formal [Previsto] |
| age de operador | `~/.config/sops/age/keys.txt` (dev host; también bajo `/persist` en `/home`) | Editar, descifrar y `updatekeys` de los secretos | Sin copia offline formal [Previsto] |
| Password del repo restic | Producción: `/var/lib/restic/password` vía sops. QA: `/var/lib/restic/qa-password` | El repositorio restic entero (está cifrado) | Producción depende de la age; QA es fija |
| Repositorio restic | `/var/backup` (mismo disco que los datos) | Todos los snapshots | Sin réplica offsite |
| Copias offline de claves | Custodia física o cifrada | Recuperar si se pierden las dos claves age | No existe aún |

Consecuencia honesta: si se pierden a la vez el disco y las claves, los
secretos **no se recuperan**; hay que recrearlos en su origen. Y como el
password de restic vive cifrado con la misma age, perder la age también deja
ilegible el backup aunque exista.

## 3. RPO/RTO

`RPO` = cuánto dato se puede perder; `RTO` = cuánto tarda la recuperación.
Los valores de hoy son límites, no mediciones; los objetivos son
**[Propuesto, no medido]** hasta que haya simulacro.

| Dato | RPO hoy | RTO hoy | Objetivo propuesto |
|---|---|---|---|
| Configuración del sistema (repo git) | 0 si el push está al día; si no, el último commit local | ~15 min (clonar + `nix flake check`) | RPO 0; RTO 1 h |
| Sistema de la VM (rebuild) | 0 (config reproducible) | No medido | RTO 1–2 h |
| `/persist` (estado de servicios, claves, restic) | **Indefinido**: sin copia offsite, la última copia puede ser nunca | No medido | RPO 24 h; RTO 2–4 h |
| `/home` (datos de usuario) | **Indefinido**: no hay backup automático | No medido | RPO 24 h; RTO 4 h |
| Secretos | La fecha de la última copia offline (hoy no hay) | 1 h si hay copia; si no, **irrecuperable** | RPO por rotación; RTO 1 h |

No dar por buenos los objetivos hasta medirlos en un simulacro (§6).

## 4. Escenarios

| Escenario | Qué sobrevive | Qué se pierde hoy | Procedimiento |
|---|---|---|---|
| Disco de la VM perdido o reemplazado | Repo git; claves si están en custodia | `/persist`, `/home`, repo restic de QA, generaciones | §5.2 → §5.3 → §5.4 |
| Host completo perdido (hardware) | Repo git; claves en custodia | Todo lo local, incluidos clones sin push | §5.1 → §5.2 → §5.3 → §5.4 |
| Clave age perdida | El otro recipient, si existe | Acceso a los secretos; el repo restic si su password dependía de ella | §5.5 |
| Repositorio restic corrupto | El resto de los snapshots legibles | Los snapshots dañados | §5.6 |
| `/persist` perdido o vacío | `/home` y `/nix` (subvolúmenes aparte), si el disco vive | Estado de servicios, claves, restic, Grafana, Headscale | §5.7 |

## 5. Procedimientos

### 5.1 Reconstruir desde el flake [Hoy, probado en VM]

```bash
git clone git@github.com:enerBydev/nixos-config.git
cd nixos-config
git checkout <commit>          # el que registró la generación, si se conoce
nix flake check
nix build .#checks.x86_64-linux.vm-enerbyvm
```

En un host ya instalado:

```bash
sudo nixos-rebuild switch --flake .#enerbyvm
```

`/nix` se reconstruye, no se restaura. Si el host no arranca pero el disco vive,
prueba antes [Rollback](rollback.md).

### 5.2 Reinstalar el host [Documentado, no ejecutado]

Con el destino arrancado en un instalador NixOS y SSH root habilitado:

```bash
nix run github:nix-community/nixos-anywhere -- --flake .#enerbyvm root@<target>
```

- **Hoy no existe ningún módulo disko en el repo**, así que esta ruta no puede
  particionar: el esquema manual está en [Install host §3](install-host.md#3-instalación-manual-hoy).
- Con cifrado, las claves van por archivo local:
  `--disk-encryption-keys <archivo-local> <ruta-en-destino>`, nunca desde git.
- Formatea el disco: **el restore debe venir de una copia externa**, porque el
  repo restic local muere en este paso.
- Tras instalar, el primer `switch` puede quedarse sin contraseña de `enerby`
  (`mutableUsers = false`): ten consola de root y restaura la clave age antes
  de reiniciar (§5.4).

### 5.3 Restaurar datos con restic [Probado en VM de tests; producción Documentado, no ejecutado]

```bash
restic -r <repo> --password-file <passwordFile> snapshots
restic -r <repo> --password-file <passwordFile> check
mkdir -p /mnt/restore
restic -r <repo> --password-file <passwordFile> restore latest --target /mnt/restore
# Verifica antes de copiar: checksums o diff de archivos clave
```

- `<repo>` y el password salen de la custodia offline o de sops; nunca de este
  documento. Cómo se crean y retienen los snapshots: [Backup](backup.md).
- Ojo con las rutas: restic guarda rutas absolutas tal como se pasaron. Si
  `paths` apunta a `/var/lib/...`, el restore cae en
  `/mnt/restore/var/lib/...`, no en `/mnt/restore/persist/var/lib/...`.
  Define `my.backup.restic.paths` sobre la ruta física `/persist/...` o copia
  cada ruta a mano a su destino.
- Restaura a un directorio temporal, verifica y recién entonces copia a
  `/mnt/persist` o `/mnt/home`.
- No restaures `/nix`.

### 5.4 Reinstalar la clave age [Documentado, no ejecutado]

El procedimiento completo (backup cifrado, restauración en dev host y en host)
está en [Key custody §3–§4](key-custody.md#3-backup-cifrado-offline). En un DR
el orden importa:

1. Consigue la clave desde la copia offline (`/tmp/keys-restored.txt`).
2. Instálala en el host: `sudo install -d -m 700 /var/lib/sops-nix` y
   `sudo install -m 400 -o root -g root /tmp/keys-restored.txt /var/lib/sops-nix/age.key`.
3. `sudo nixos-rebuild switch --flake .#enerbyvm`.
4. Verifica `/run/secrets`, los permisos y el login de `enerby` **sin cerrar**
   la sesión actual.
5. Borra la copia temporal.

Si no hay copia offline: genera claves nuevas y rota todo
([Secret rotation](secret-rotation.md)); el ciphertext viejo queda muerto.

### 5.5 Pérdida de la clave age

| Caso | Qué hacer |
|---|---|
| Queda otro recipient que descifra | Usa esa clave, añade una nueva con `updatekeys`, retira la perdida y rota los valores ([Key custody §5](key-custody.md#5-pérdida-de-clave)). |
| No queda ningún recipient | Los archivos son irrecuperables: recrea cada secreto en su origen (Cloudflare, ntfy, Attic…), nuevo `.sops.yaml` y re-cifra. Git no ayuda. |
| Se perdió solo la del host | Restaura su copia en `/var/lib/sops-nix/age.key` o genera otra y añádela como recipient. |
| Se perdió el password de restic | Si está cifrado con la age perdida, el repo también queda ilegible: guarda una copia del password en la custodia offline, separada de la clave. |

### 5.6 Repositorio restic corrupto [Documentado, no ejecutado]

```bash
cp -a <repo> <repo>.antes-de-reparar        # nunca reparar sobre la única copia
restic -r <repo> --password-file <pw> check
restic -r <repo> --password-file <pw> check --read-data-subset=10%
restic -r <repo> --password-file <pw> rebuild-index
restic -r <repo> --password-file <pw> repair index
restic -r <repo> --password-file <pw> repair snapshots
```

- No ejecutes `prune` ni `forget` sobre un repo sospechoso: pueden borrar lo
  que aún se recupera.
- `restic recover` intenta construir un repo nuevo con los packs legibles; su
  sintaxis exacta se consulta con `restic help recover`.
- Si no se recupera, el backup está perdido: hoy no hay segunda copia. El repo
  de QA (`/var/backup/restic-qa`) es desechable; el de producción no existe.

### 5.7 Pérdida de /persist [Documentado, no ejecutado]

Síntoma: el arranque falla en stage 1 (`/persist` es `neededForBoot`) o el
sistema arranca sin estado. `/home` es otro subvolumen: los datos de usuario
sobreviven si el disco vive.

Desde un ISO, con el disco intacto:

```bash
lsblk   # el UUID de la raíz está en modules/hosts/enerbyvm/_hardware-configuration.nix
sudo mount -o subvol=root /dev/disk/by-uuid/<uuid-raiz> /mnt
sudo mount -o subvol=home /dev/disk/by-uuid/<uuid-raiz> /mnt/home
sudo mkdir -p /mnt/boot && sudo mount <esp> /mnt/boot

# Solo si el subvolumen persist ya no existe: se crea desde el top-level.
sudo mount -o subvolid=5 /dev/disk/by-uuid/<uuid-raiz> /tmp/btrfs-top
sudo btrfs subvolume create /tmp/btrfs-top/persist
sudo umount /tmp/btrfs-top
sudo mkdir -p /mnt/persist
sudo mount -o subvol=persist /dev/disk/by-uuid/<uuid-raiz> /mnt/persist

# Restaura /persist desde restic (§5.3) y reinstala la clave age (§5.4).
sudo nixos-enter --root /mnt
# Dentro del chroot:
# nixos-rebuild boot --flake <ruta-repo-dentro-del-chroot>#enerbyvm
```

Si `/persist` existe y solo faltan rutas concretas, restaura esas rutas desde
restic y reconstruye sin reinstalar.

## 6. Simulacro

| Simulacro | Comando | Estado |
|---|---|---|
| El sistema arranca desde el repo | `nix build .#checks.x86_64-linux.vm-enerbyvm` | [Hoy] |
| Backup + restore dentro de la VM | `nix build .#checks.x86_64-linux.vm-enerbyvm.driver` y `./result/bin/nixos-test-driver -o /tmp/opencode/vm-backup-out` (requiere `/dev/kvm`) | [Hoy] |
| Restore desde un repo offsite | §5.3 | [Documentado, no ejecutado] |
| Reinstalar con nixos-anywhere + disko | §5.2 | [Documentado, no ejecutado] |
| Pérdida de `/persist` en la VM | §5.7 | [Documentado, no ejecutado] |
| Pérdida de la clave age | §5.5 | [Documentado, no ejecutado] |
| Medir RPO/RTO reales | Cronometrar §5.1–§5.4 | [Documentado, no ejecutado] |

## 7. Checklist de fin

- [ ] El host arranca solo y `systemctl is-system-running` da `running`.
- [ ] Login de `enerby` probado en una sesión nueva (con sops activo).
- [ ] `/run/secrets` desplegado con `root:root 0400`.
- [ ] Datos persistentes restaurados y verificados (checksum o diff).
- [ ] `restic check` del repo usado, en verde.
- [ ] Anotado qué se perdió, qué backup se usó y el RTO real.
- [ ] Si una clave estuvo expuesta o se perdió, rotados los secretos.