---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbook: desplegar un cambio

> **Estado:** [Hoy] despliegue manual local sobre `enerbyvm`. El despliegue
> remoto push/pull está [previsto, no probado] (ADR-0008).

## Alcance

Hoy solo existe `enerbyvm`. El flujo probado es: evaluar y construir en la
máquina de desarrollo, y aplicar en el host de destino con `nixos-rebuild`.
Colmena, comin y deploy-rs están decididos pero no implementados.

## 1. Antes de desplegar

- [ ] El cambio está commiteado. Los flakes solo ven archivos rastreados por
      git; un archivo sin `git add` no entra en el build.
- [ ] `git status --short` está limpio o solo tiene cambios intencionales.
- [ ] Sabes qué host vas a tocar (`enerbyvm` es una VM).
- [ ] Hay consola de respaldo y una generación anterior arrancable.

Evaluación y builds:

```bash
nix flake check --no-build
nix build .#checks.x86_64-linux.host-enerbyvm
nix build .#checks.x86_64-linux.vm-enerbyvm   # requiere KVM, tarda
nix flake check                              # ambos checks
```

El test de VM arranca el sistema, espera `multi-user.target`, comprueba el
usuario `enerby`, que zsh responde y que systemd llega a estado estable.
Cámbialo también si tocas kernel, boot, Home Manager o el escritorio.

## 2. Construir sin tocar nada [Hoy]

```bash
sudo nixos-rebuild build --flake .#enerbyvm
sudo nixos-rebuild build-vm --flake .#enerbyvm
./result/bin/run-enerbyvm-vm
```

`build` deja `result/` con el sistema. `build-vm` genera un runner de QEMU; no
modifica el host donde lo ejecutas.

## 3. Aplicar en el host [Hoy]

Desde la raíz del repo, en el host de destino:

```bash
# Activa el sistema hasta el próximo reinicio. No crea entrada de arranque.
sudo nixos-rebuild test --flake .#enerbyvm

# Activa y crea la entrada de arranque. Es el despliegue real.
sudo nixos-rebuild switch --flake .#enerbyvm

# Solo crea la entrada de arranque, sin activar. Úsalo si cambias kernel o bootloader.
sudo nixos-rebuild boot --flake .#enerbyvm
```

Orden recomendado: `test` → comprobar → `switch`. Si `test` rompe algo, un
reinicio vuelve a la generación anterior.

## 4. Verificar el despliegue

```bash
systemctl is-system-running --wait
journalctl -b -p err --no-pager
nix-env --list-generations --profile /nix/var/nix/profiles/system | tail -n 3
readlink -f /run/current-system
```

Además, comprueba el servicio que cambió (`systemctl status <servicio>`) y que
la sesión de usuario sigue funcionando tras el cambio de Home Manager.

## 5. CI

Los workflows del repo ejecutan:

- `docs-check`: `bash docs/internal/tools/check-docs.sh`.
- `flake-check`: evaluación (`--no-build`) y build del toplevel de `enerbyvm`.
- `vm-test`: manual, solo en runner con KVM.

No mergees con checks rojos.

## 6. Despliegue remoto [Previsto, no probado]

ADR-0008 decide `nixos-rebuild` para la PC diaria, Colmena en LAN, comin
(pull) en cloud/malla y deploy-rs opcional. Nada de eso está configurado: no
hay claves SSH de despliegue ni hosts remotos en el repo. `nixos-rebuild
--target-host` existe como mecanismo nativo, pero exige acceso root por SSH y
tampoco está probado aquí.

## 7. Si algo falla

No sigas aplicando cambios: ve a [Rollback](rollback.md). Guarda
`journalctl -b` y el número de generación antes de tocar nada más.