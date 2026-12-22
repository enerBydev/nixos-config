---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbook: instalar un host

> **Estado:** [Hoy] instalación manual de NixOS + despliegue del flake, y VM de
> prueba con `build-vm`. La instalación automática con nixos-anywhere + disko
> está [prevista, no probada]: no hay configuración disko en el repo.

## 1. Elige el camino

| Situación | Camino |
|---|---|
| Probar el sistema sin tocar nada | VM de prueba (`build-vm`). |
| Instalar en una máquina existente | Instalación manual desde ISO. |
| Provisionar una máquina remota nueva | nixos-anywhere + disko (previsto). |

**Aviso:** instalar formatea el disco. Verifica el dispositivo dos veces
(`lsblk -d -o NAME,SIZE,MODEL,SERIAL`) y ten consola física o remota.

## 2. Probar en VM [Hoy]

```bash
sudo nixos-rebuild build-vm --flake .#enerbyvm
./result/bin/run-enerbyvm-vm
```

Es el mismo sistema que el host de pruebas, sin tocar la máquina donde se
ejecuta.

## 3. Instalación manual [Hoy]

Requisitos: ISO de NixOS, red, el repo accesible y consola.

### Particionar y montar

El perfil objetivo (ADR-0017) es btrfs con subvolúmenes explícitos (`root`,
`home`, `nix`, `var` cuando aplique) y swap dimensionada para hibernación en la
PC diaria. Ejemplo para un disco único UEFI; **adáptalo**:

```bash
# SOLO en el disco de destino, ya verificado.
sudo sgdisk --zap-all /dev/nvme0n1
sudo sgdisk -n1:0:+1G      -t1:ef00 -c1:ESP
sudo sgdisk -n2:0:+<swap>G -t2:8200 -c2:swap
sudo sgdisk -n3:0:0       -t3:8300 -c3:nixos

sudo mkfs.fat -F32 /dev/nvme0n1p1
sudo mkswap -L swap /dev/nvme0n1p2
sudo mkfs.btrfs -L nixos /dev/nvme0n1p3

sudo mount /dev/nvme0n1p3 /mnt
sudo btrfs subvolume create /mnt/root /mnt/home /mnt/nix /mnt/var
sudo umount /mnt

sudo mount -o subvol=root /dev/nvme0n1p3 /mnt
sudo mkdir -p /mnt/home /mnt/nix /mnt/var /mnt/boot
sudo mount -o subvol=home /dev/nvme0n1p3 /mnt/home
sudo mount -o subvol=nix  /dev/nvme0n1p3 /mnt/nix
sudo mount -o subvol=var  /dev/nvme0n1p3 /mnt/var
sudo mount /dev/nvme0n1p1 /mnt/boot
sudo swapon /dev/nvme0n1p2
```

`<swap>` es un placeholder: mínimo el tamaño de la RAM en el host que hiberna.
En BIOS/legacy el esquema cambia (partición BIOS boot y GRUB sobre disco).

### Generar el hardware config

```bash
sudo nixos-generate-config --root /mnt
```

Copia `/mnt/etc/nixos/hardware-configuration.nix` al repo como
`modules/hosts/<host>/_hardware-configuration.nix`. El prefijo `_` evita que
import-tree lo cargue solo: hay que listarlo en el `default.nix` del host.

### Componer el host

Sigue [Configuración](../configuration.md): crea
`modules/hosts/<host>/default.nix`, importa el hardware y los módulos
(core, red, Home Manager, escritorio) y ajusta `my.networking.hostName` y
`my.boot.grubDevice` en el host si corresponde.

### Instalar

Desde el repo, dentro del ISO:

```bash
# Requiere red y el repo disponible en el ISO.
sudo nixos-install --flake .#<host>
# Pide la contraseña de root; no uses --no-root-password salvo que tengas
# otro acceso garantizado.
```

Reinicia, entra y aplica el flake desde el sistema instalado:

```bash
sudo nixos-rebuild switch --flake .#<host>
```

## 4. nixos-anywhere + disko [Previsto, no probado]

Diseñado para provisionar máquinas remotas: el destino se arranca en un
instalador con SSH root habilitado y nixos-anywhere hace kexec e instala.

Comando base, cuando exista la configuración del host:

```bash
nix run github:nix-community/nixos-anywhere -- --flake .#<host> root@<target>
```

- `<target>` es un placeholder: nada de IPs privadas en la documentación.
- disko declarará particiones y filesystems; **hoy no existe ningún módulo
  disko en el repo**, así que esta ruta no se puede ejecutar. Sin disko, el
  particionado sigue siendo manual.
- Con cifrado, las claves se pasan desde un archivo local
  (`--disk-encryption-keys`), nunca desde git.
- Pruébalo primero en una VM y luego en una máquina sin datos.

## 5. Checklist posterior

- [ ] Arranca solo (sin ISO) y llega a `multi-user.target`.
- [ ] `hostname` es el esperado y la red funciona.
- [ ] Login del usuario y shell (`zsh`) operativos.
- [ ] Swap activo; hibernación probada si el host la requiere
      (pendiente, OQ-024).
- [ ] Secretos desplegados (pendiente de sops; ver
      [Secret rotation](secret-rotation.md)).
- [ ] `nix flake check` verde con el commit instalado.

## 6. Problemas comunes

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| No bootable device | Bootloader o firmware mal configurado. | Revisar UEFI/BIOS; reinstalar el bootloader desde ISO. |
| GRUB rescue | Partición de boot o UUID cambiados. | Entrar con ISO y reconstruir el bootloader. |
| El host no aparece en `nixosConfigurations` | Falta el módulo del host. | Revisar `modules/hosts/<host>/default.nix`. |
| El hardware config se ignora | Prefijo `_` y no está importado. | Añadirlo a la lista del host. |
| El build descarga todo | Sin caché binaria. | Esperar el primer build o configurar sustituters. |