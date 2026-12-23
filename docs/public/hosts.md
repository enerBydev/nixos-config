---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Hosts

Un host es una máquina concreta con su configuración NixOS. Cada host tiene su
hardware versionado y compone los módulos que necesita. Hoy existen `enerbyvm`
y `enerbyservice` (plantilla, solo build); los demás son objetivos de diseño y se
irán añadiendo por issues.

## Vista rápida

| Host | Estado | Rol | Escritorio | Despliegue previsto |
|---|---|---|---|---|
| `enerbypc` | Objetivo | PC diaria: gaming y ofimática. | COSMIC | Push local |
| `enerbydev` | Objetivo | PC diaria + workstation de desarrollo. | COSMIC | Push local |
| `enerbywork` | Objetivo | Workstation full dev, local o remota. | COSMIC | Push local o LAN |
| `enerbyservice` | En el repo | VPS declarativo de servicios. | Sin DE | Pull desde git |
| `enerbyvm` | En el repo | Entorno de pruebas en VM. | COSMIC | Manual |

"Push" significa que un controlador despliega por SSH; "pull", que el propio host
consulta git y aplica. El VPS no necesita SSH entrante.

## Qué define a un host

- `_hardware-configuration.nix`: discos, sistemas de archivos, swap, kernel.
- La lista de módulos: sistema, Home Manager, escritorio, features.
- Identidad: hostname, usuarios, grupos y claves autorizadas.
- Almacenamiento: particiones, subvolúmenes y swap.
- Secretos: qué claves descifra y qué archivos necesita.
- Despliegue: push, pull o manual según el alcance.

## enerbyvm (hoy)

Es el banco de pruebas. Corre en QEMU, usa btrfs con subvolúmenes `home` y `nix`
más swap, y tiene COSMIC con su greeter. El check `vm-enerbyvm` arranca la VM,
espera a `multi-user.target`, comprueba el usuario `enerby`, que zsh responde y
que systemd llega a estado estable. Todo cambio debería pasar por aquí antes de
tocar otros hosts.

## enerbyservice (hoy)

VPS de servicios, sin escritorio. Compone el perfil `server` y una plantilla de
hardware (`_hardware-configuration.nix`) con root ext4 en `/dev/sda1`, swapfile
y el perfil `qemu-guest`. Es **solo build**: no se despliega. La plantilla debe
sustituirse por la salida real de `nixos-facter`/`disko` durante la instalación;
los nombres de disco y el swap son supuestos. El arranque queda en
`my.boot.grubDevice = "nodev"` porque el VPS arranca en UEFI: así un despliegue
accidental nunca escribe GRUB en el MBR. `nix flake check` lo evalúa, pero no hay
test de VM para este host.

## Hosts objetivo

- **enerbypc.** Máquina de uso diario para gaming y ofimática. Es el host donde
  la hibernación es requisito.
- **enerbydev.** La misma PC diaria más el papel de desarrollo: toolchain,
  builders y entornos de proyecto.
- **enerbywork.** Workstation de desarrollo completa, local o remota; acceso
  headless por SSH o malla cuando no está delante.

## Políticas comunes

### Escritorio

COSMIC es el único escritorio objetivo en hosts gráficos. Servidores y nodos de
malla no llevan entorno gráfico. Cambiar de escritorio es una decisión de
arquitectura, no un ajuste local.

### Almacenamiento

- btrfs con subvolúmenes explícitos (`root`, `home`, `nix` y `var` cuando aplique).
- Swap dimensionada para hibernación en la PC diaria (mínimo, el tamaño de la
  RAM) y opcional en servidores.
- El dispositivo de reanudación se deriva de la swap configurada, no se escribe a
  mano.
- El cargador de arranque usa UUID, nunca nombres de dispositivo volátiles.
- Si hay cifrado de disco, el swap se cifra y la hibernación se diseña teniendo
  eso en cuenta.

### Plataformas

Solo Linux: `x86_64-linux` obligatorio y `aarch64-linux` opcional. No hay soporte
para WSL ni macOS.

### Red y acceso

- Firewall activo y SSH endurecido (sin login de root, sin contraseña).
- El diseño prevé una malla privada Zero-Trust; el acceso no depende de exponer
  SSH a Internet.
- Secretos distribuidos con sops-nix, nunca en texto plano.

### Identidad

Un usuario personal (`enerby`) en los hosts de uso humano; los servicios usan
cuentas de sistema propias de NixOS.

## Añadir un host

Sigue [Configuración](configuration.md): crea
`modules/hosts/<host>/default.nix`, versiona su hardware, compón los módulos y
construye. Los checks por host se generan automáticamente.

## Estado actual

Pre-alpha: `enerbyvm` está definido y `enerbyservice` existe solo como build con
hardware de plantilla. La tabla de hosts objetivo describe el diseño, no máquinas
ya gestionadas por este repositorio.