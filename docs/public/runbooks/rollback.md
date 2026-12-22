---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbook: rollback

> **Estado:** [Hoy] rollback local por generaciones en `enerbyvm`. El rollback
> por snapshots btrfs está [previsto, no probado] (ADR-0017).

## Cuándo

- Un `nixos-rebuild switch` dejó un servicio, el login o el escritorio roto.
- Un kernel o bootloader nuevo no arranca.
- Necesitas comparar una generación anterior antes de seguir depurando.

Si además se perdieron datos o el disco no está, esto no basta: ve a
[Disaster recovery](disaster-recovery.md).

## Ruta rápida

1. ¿No arranca? Menú de GRUB → generación anterior.
2. ¿Arranca pero algo está roto? `nixos-rebuild switch --rollback`.
3. ¿Necesitas una generación concreta? Lista y activa esa generación.

## 1. Rollback desde GRUB [Hoy]

Al arrancar, en el menú de GRUB elige la entrada anterior de NixOS
("NixOS - Configuration N (fecha)"). Es una selección de arranque: sirve para
entrar y diagnosticar; después puedes hacerla permanente con el rollback en
caliente.

Si el menú no aparece, reinicia y mantén pulsada `Shift` (BIOS) o `Esc` (UEFI).

## 2. Rollback en caliente [Hoy]

Lista generaciones:

```bash
sudo nixos-rebuild list-generations
# Alternativa estable:
nix-env --list-generations --profile /nix/var/nix/profiles/system
```

Vuelve a la inmediatamente anterior:

```bash
sudo nixos-rebuild switch --rollback
```

Verifica:

```bash
readlink -f /run/current-system
systemctl is-system-running --wait
```

## 3. Activar una generación concreta [Hoy, manual]

Si la penúltima tampoco sirve:

```bash
sudo nix-env --profile /nix/var/nix/profiles/system --switch-generation <N>
sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch
```

La entrada de GRUB de esa generación ya existe si se creó con `switch` o
`boot`. Este camino no reinstala el bootloader.

## 4. Qué revierte y qué no

| Revierte | No revierte |
|---|---|
| Sistema NixOS, kernel y servicios. | Archivos de `/home` y de `/var`. |
| Home Manager del usuario: va en la misma generación (ADR-0005). | Bases de datos y migraciones ya ejecutadas. |
| Paquetes y configuración declarativa. | Secretos ya rotados o desplegados. |

`stateVersion` no se toca al volver atrás. Si una migración de datos cambió
formatos, el binario viejo puede no leerlos: restaura datos desde backup, no
solo la generación.

## 5. Límites actuales

- `nix.gc` borra generaciones de más de 30 días, semanalmente
  (`modules/system/core/nix.nix`). Pasado ese plazo no hay rollback local.
- `boot.loader.grub.configurationLimit = 10`: GRUB conserva como máximo 10
  generaciones. Si necesitas volver a una anterior a esas 10, ya no estará en
  el menú; el resto se poda al reconstruir.
- No hay snapshots btrfs automatizados: ADR-0017 los contempla, no están
  implementados.
- El rollback es por host. `enerbyvm` y una máquina física no comparten
  generaciones.

## 6. Si el sistema no arranca

1. Prueba generaciones anteriores en GRUB.
2. Si GRUB está roto, arranca un ISO de NixOS, monta el sistema y entra con
   `nixos-enter` para reconstruir el bootloader. Es una guía de recuperación:
   no está probada en este repo. Detalle en
   [Disaster recovery](disaster-recovery.md).

## 7. Después del rollback

- Anota generación buena, generación rota y commit.
- Conserva la generación rota para diagnóstico.
- Abre un Issue con el error y los logs; no borres la evidencia.