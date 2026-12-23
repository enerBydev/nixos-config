---
status: draft
version: 0.1.0
updated: 2026-12-23
owner: enerby
---

# Runbook: hibernación (suspend-to-disk) y resume

> **Estado:** [Hoy] el preflight en la VM de tests (`vm-enerbyvm`) verifica
> swap activo, `resume=` y soporte del kernel. El round-trip completo
> (hibernar, apagar y despertar) es **[Previsto, requiere consola o
> encendido físico]** y no lo ejecuta ningún test automático.

## Cómo está cableado

- `modules/system/core/boot.nix` deriva `boot.resumeDevice` del primer
  `swapDevices` (`boot.resumeDevice = (head swapDevices).device`). No se
  escribe a mano.
- El initrd systemd traduce `boot.resumeDevice` a `resume=` en la cmdline
  del kernel; el kernel despierta de la imagen de hibernación antes de
  montar el sistema.
- `powerManagement.enable = true` activa logind y los targets de
  hibernación (`systemctl hibernate`).
- El swap debe caber la RAM: el kernel rechaza hibernar si no hay espacio
  para la imagen. `enerbyvm` tiene 8.4G de swap para 3.8G de RAM.

## Preflight automático (VM, sin round-trip)

`modules/checks/vm-tests.nix` añade al nodo de test un disco de swap de
2304 MiB (la RAM del nodo son 2048 MiB) y asserta:

| Comprobación | Comando en `testScript` |
|---|---|
| Swap activo | `grep -q '^/dev/vdb ' /proc/swaps` |
| Resume apunta al swap | `grep -q 'resume=/dev/vdb' /proc/cmdline` |
| El kernel soporta hibernar | `grep -qw disk /sys/power/state` |
| Swap ≥ RAM | `awk '/MemTotal/ {ram=$2} /SwapTotal/ {exit !($2 >= ram)}' /proc/meminfo` |

Ejecutarlo:

```bash
nix build .#checks.x86_64-linux.vm-enerbyvm.driver
./result/bin/nixos-test-driver -o /tmp/opencode/vm-hibernation-out
```

El driver no puede despertar la VM: tras `hibernate` la máquina se apaga y
el test termina. Por eso el round-trip no es automatizable aquí.

## Round-trip manual (requiere consola/encendido físico)

En un host con swap ≥ RAM y `resume=` apuntando al swap:

1. Antes de hibernar, deja una marca en tmpfs (sobrevive porque la RAM se
   guarda en la imagen): `touch /tmp/antes-de-hibernar`.
2. `systemctl hibernate`. La máquina escribe la imagen y se apaga.
3. Enciéndela con el botón/consola (no se puede hacer por SSH).
4. GRUB arranca la misma generación; el kernel lee `resume=` y restaura la
   imagen antes del userspace.
5. Evidencia: `test -e /tmp/antes-de-hibernar`, `cat /proc/cmdline` con
   `resume=`, `systemctl status systemd-hibernate.service` y
   `swapon --show` sin la imagen consumida.

## Riesgos

- **Swap < RAM**: el kernel aborta la hibernación por falta de espacio.
- **Swapfile**: además de `resume=<dispositivo del fs>` hace falta
  `resume_offset=` (offset físico del fichero). Un `resume=` apuntando al
  fichero no despierta la máquina.
- **Swap cifrada con `randomEncryption`**: la clave se pierde al apagar y
  la imagen no se puede leer.
- **Firmware/TPM**: Secure Boot, TPM o un `noresume` en la cmdline pueden
  deshabilitar el resume.
- **Sin driver en el initrd**: el kernel no encuentra el swap y arranca de
  cero (se pierde el estado, no el sistema).
