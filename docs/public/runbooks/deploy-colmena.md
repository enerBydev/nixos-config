---
status: draft
version: 0.1.0
updated: 2026-12-22
owner: enerby
---

# Runbook: desplegar enerbyvm con Colmena

> **Estado:** [Hoy] el hive `colmenaHive` está definido, evaluado y
> construido. `colmena apply` está [previsto, no probado]: todavía no se ha
> desplegado nada con Colmena desde este repo.

## Alcance

ADR-0008 decide Colmena para hosts de la LAN. Hoy el único nodo es
`enerbyvm`, una VM de QA alcanzable por SSH con clave desde el equipo de
desarrollo. El hive vive en `modules/hosts/enerbyvm/default.nix` y comparte
la misma configuración NixOS que `nixosConfigurations.enerbyvm`.

## Requisitos

- Acceso SSH por clave a la VM (`ssh <target-user>@<target>`), sin contraseña.
- `sudo` sin contraseña para el usuario de despliegue **en la VM**. Es una
  regla SOLO de QA: la VM es desechable. **No copiarla a producción.**
- Nix con flakes y el repo commiteado: un flake solo ve archivos rastreados.
- Colmena sin instalarla: `nix run nixpkgs#colmena -- ...`.

## 1. Evaluar el hive

```bash
nix eval --json .#colmenaHive.nodes.enerbyvm.config.deployment
nix run nixpkgs#colmena -- eval -E '{ nodes, ... }: nodes.enerbyvm.config.deployment'
```

`colmenaHive` no es un output estándar de flake: `nix flake check` lo
ignora con el warning `unknown flake output 'colmenaHive'`. No es un error.

## 2. Construir sin desplegar

```bash
nix run nixpkgs#colmena -- build --on enerbyvm
# Alternativas directas:
nix build .#checks.x86_64-linux.host-enerbyvm
nix build .#nixosConfigurations.enerbyvm.config.system.build.vm
```

`buildOnTarget = false`: la VM no compila; recibe el cierre ya construido en
el equipo de desarrollo.

## 3. Desplegar [previsto, no probado]

```bash
nix run nixpkgs#colmena -- apply --on enerbyvm
# Selección por tag (el nodo lleva `vm` y `qa`):
nix run nixpkgs#colmena -- apply --on @qa
```

`apply` = construir, copiar y activar. Usa `build` o `--dry-run` antes de
tocar la VM y no despliegues con cambios sin commitear.

## 4. Verificar

```bash
ssh <target-user>@<target> 'systemctl is-system-running --wait'
ssh <target-user>@<target> 'nix-env --list-generations --profile /nix/var/nix/profiles/system | tail -n 3'
```

## 5. Rollback

Colmena no tiene subcomando de rollback: vuelve a una generación buena en el
host (ver [Rollback](rollback.md)):

```bash
ssh <target-user>@<target> 'sudo nixos-rebuild switch --rollback'
```

Si el sistema no arranca, elige la generación anterior en GRUB.

## Advertencias

- La regla `sudo` NOPASSWD de `enerbyvm` es de una VM desechable. No
  copiarla a producción.
- `apply` reinicia servicios; hazlo en ventana de mantenimiento.
- Notificación de deploy con ntfy: pendiente (OQ-003 de ADR-0008).
