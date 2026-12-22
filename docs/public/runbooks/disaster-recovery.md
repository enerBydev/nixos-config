---
status: draft
version: 0.1.1
updated: 2026-12-21
owner: enerby
---

# Runbook: disaster recovery

> **Estado:** [Hoy] solo la reconstrucción desde el repo. La restauración de
> datos con restic y la custodia de claves están [previstas, no probadas]
> (ADR-0011 y ADR-0006).

## Qué protege hoy cada cosa

| Elemento | Protección actual | Estado |
|---|---|---|
| Configuración del sistema | Repo git + `flake.lock` | [Hoy] |
| Generaciones de rollback | Disco del host | [Hoy] local; se pierden con el disco |
| `/home` | Sin backup automático | [Previsto, no probado] |
| Secretos | sops-nix con `.sops.yaml`; clave de host fuera del repo | Descifrado [Hoy]; custodia offline [Previsto] |
| Bootloader | Se puede reinstalar desde ISO | Guía, no probada |

Consecuencia honesta: hoy un disco perdido significa reconstruir el sistema,
pero los datos de usuario se pierden salvo copia externa manual. El RPO de
`/home` no está definido hasta que exista el backup.

## 1. Elige el escenario

| Síntoma | Ir a |
|---|---|
| Un deploy reciente rompió el sistema. | [Rollback](rollback.md) |
| Arranca mal o no arranca, con datos en disco. | Reparar arranque. |
| Disco perdido o reemplazado. | Reinstalar y restaurar. |
| Datos borrados por error. | Restaurar backup; sin backup no hay recuperación. |

## 2. Reconstruir el sistema [Hoy]

```bash
# En la máquina de desarrollo
nix build .#checks.x86_64-linux.host-enerbyvm
nix build .#checks.x86_64-linux.vm-enerbyvm

# Tras reinstalar el host (ver install-host.md)
sudo nixos-rebuild switch --flake .#<host>
```

El repo + `flake.lock` reproducen el sistema. `/nix` no se restaura desde
backup: se reconstruye.

## 3. Reparar el arranque [Guía, no probado]

Desde un ISO de NixOS, con el disco intacto:

```bash
# Identifica y monta el sistema (ejemplo; ajusta dispositivos y subvolúmenes)
lsblk
sudo mount -o subvol=root /dev/<disco> /mnt
sudo mount -o subvol=nix  /dev/<disco> /mnt/nix
sudo mount -o subvol=home /dev/<disco> /mnt/home
sudo mount /dev/<esp> /mnt/boot   # si es UEFI
sudo nixos-enter --root /mnt
# Dentro del chroot, con el repo visible en <ruta-repo>:
nixos-rebuild boot --flake <ruta-repo>#<host>
reboot
```

Requiere que el repo esté accesible desde el ISO (red o copia local) y que la
ruta sea la que se ve **dentro** del chroot. Si el fallo es de hardware, no
insistas: reinstala.

## 4. Restaurar datos [Previsto, no probado]

ADR-0011 decide restic offsite con test de restore obligatorio. Aún no hay
repositorio ni job configurado. Cuando exista:

```bash
restic -r <repo> snapshots
restic -r <repo> check
restic -r <repo> restore latest --target /mnt/home
```

- `<repo>` y la contraseña se obtienen de la custodia offline o de sops, nunca
  de este documento.
- Restaura `/home` (y las rutas persistentes declaradas), no `/nix`.
- Verifica checksums o compara archivos clave antes de dar el restore por bueno.
- El restore debe haberse probado con `runNixOSTest` (ADR-0011), no solo
  ejecutado a mano.

## 5. Recuperar secretos

La clave age maestra vive fuera del repo (custodia offline). Sin ella los
secretos cifrados son irrecuperables (ADR-0006). Si se perdió:

1. Restaura la copia offline si existe.
2. Si no existe, genera claves nuevas y rota todos los secretos:
   ver [Secret rotation](secret-rotation.md).
3. Revisa qué host podía descifrar qué y por qué.

## 6. Simulacro mínimo

[Hoy]:

```bash
nix build .#checks.x86_64-linux.vm-enerbyvm   # el sistema arranca de cero
sudo nixos-rebuild build-vm --flake .#enerbyvm
./result/bin/run-enerbyvm-vm
```

Los dos arrancan el sistema completo desde el repo. Ninguno prueba el restore
de datos: eso queda pendiente hasta que exista restic (TASK-045/046).

## 7. Checklist de fin

- [ ] El host arranca solo y `systemctl is-system-running` da `running`.
- [ ] Login de `enerby` y shell operativos.
- [ ] Datos persistentes restaurados y verificados.
- [ ] Secretos desplegados en `/run/secrets` con permisos esperados.
- [ ] `nix flake check` sigue verde con el commit reconstruido.
- [ ] Se anotó qué se perdió y qué backup se usó.