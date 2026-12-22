---
status: draft
version: 0.1.0
updated: 2026-12-22
owner: enerby
---

# Runbook: kernel y módulos out-of-tree

> **Estado:** [Hoy] el módulo existe y `enerbyvm` lo importa con los valores
> por defecto (kernel 6.18.70 de nixpkgs stable, sin módulos extra). Los
> hosts físicos aún no lo importan.

## Política (EPIC #39, SDN-034)

Kernel y módulos out-of-tree de **una sola instancia**. El kernel y cada
módulo que se carga deben salir del **mismo** `kernelPackages`
(p. ej. `config.boot.kernelPackages.nvidia_x11`), nunca de otro conjunto
(`pkgs.linuxPackages_6_12.nvidia_x11`). nvidia y zfs no se mezclan entre
instancias distintas.

Nix no puede comprobar en evaluación de qué conjunto salió un paquete: el
módulo se compila contra el kernel del conjunto del que viene y el fallo
aparece al cargarlo, no en `nix build`. Por eso la regla se revisa en el diff
y se verifica a mano (ver [Verificación](#verificación)).

## Qué hace el módulo

`modules/system/kernel/default.nix` expone `flake.nixosModules.kernel`:

| Opción | Default | Descripción |
|---|---|---|
| `my.kernel.package` | `pkgs.linuxPackages` | Conjunto de kernel del host. Se asigna a `boot.kernelPackages`. |
| `my.kernel.extraModulePackages` | `[]` | Módulos out-of-tree. Se asigna a `boot.extraModulePackages`. |

```nix
config = {
  boot.kernelPackages = config.my.kernel.package;
  boot.extraModulePackages = config.my.kernel.extraModulePackages;
};
```

## Cómo elegir kernel por host

Con el módulo importado, **no definas `boot.kernelPackages` directamente**:
habría dos definiciones en conflicto. Usa la opción:

```nix
{ pkgs, ... }: {
  my.kernel.package = pkgs.linuxPackages_latest; # o pkgs.linuxPackages_6_12
}
```

- El conjunto sale del nixpkgs del host (stable por defecto). Usar un kernel
  de `nixpkgs-unstable` exige la allowlist de ADR-0004; no se mezclan
  instancias.
- Para listar los conjuntos disponibles:
  `nix eval --impure --expr 'let pkgs = import <nixpkgs> {}; in builtins.filter (n: builtins.match "linuxPackages.*" n != null) (builtins.attrNames pkgs)'`
  (o `nix repl`, cargar nixpkgs y tabular `pkgs.linuxPackages_`).
- `enerbyvm` hoy no fija nada: usa el default.

## Cómo añadir módulos out-of-tree de la MISMA instancia

La referencia correcta es `config.boot.kernelPackages.<paquete>`:

```nix
{ config, ... }: {
  my.kernel.extraModulePackages = [
    config.boot.kernelPackages.v4l2loopback
  ];
}
```

Incorrecto (mezcla instancias; puede compilar y fallar al cargar):

```nix
my.kernel.extraModulePackages = [ pkgs.linuxPackages_latest.v4l2loopback ];
```

`boot.extraModulePackages` es una lista: se fusiona con lo que añadan otros
módulos (p. ej. el de nvidia), pero cada entrada debe ser de la misma
instancia.

## Ejemplo nvidia / zfs

**nvidia.** El módulo de NixOS ya escoge el driver desde el kernel del host:

```nix
services.xserver.videoDrivers = [ "nvidia" ];
hardware.nvidia = {
  modesetting.enable = true; # según el caso
  branch = "stable";        # package = config.boot.kernelPackages.nvidiaPackages.<branch>
};
```

Si necesitas fijar el paquete, hazlo desde el mismo conjunto:

```nix
hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.legacy_470;
```

Nunca `pkgs.linuxPackages_6_12.nvidia_x11`.

**zfs.** El módulo de NixOS selecciona el módulo del kernel automáticamente:
`boot.zfs.modulePackage = config.boot.kernelPackages.${boot.zfs.package.kernelModuleAttribute}`.
No añadas zfs a mano a `extraModulePackages`; si quieres otro userland:
`boot.zfs.package = pkgs.zfs_unstable;` (el módulo sigue saliendo de
`boot.kernelPackages`).

**nvidia + zfs juntos:** ambos deben salir del mismo `boot.kernelPackages`.
No mezcles zfs del kernel X con nvidia del kernel Y.

## Verificación

```bash
# Versión del kernel del host. Ojo: kernelPackages es un conjunto, no un
# paquete; la versión está en .kernel.version (boot.kernelPackages.version
# no existe).
nix eval --raw .#nixosConfigurations.enerbyvm.config.boot.kernelPackages.kernel.version

# Módulos out-of-tree declarados (nombres)
nix eval --json .#nixosConfigurations.enerbyvm.config.boot.extraModulePackages \
  --apply 'ps: map (p: p.name) ps'

# Evaluación completa sin construir
nix flake check --all-systems --no-build

# Construir el VM de tests (no lo ejecuta)
nix build .#checks.x86_64-linux.vm-enerbyvm.driver
```

En el host ya desplegado:

```bash
uname -r
modinfo -F vermagic nvidia   # debe citar la misma versión que uname -r
```

## Riesgos de mezclar

- **Módulo que no carga:** vermagic distinto (`version magic '6.12.x' should
  be '6.18.70'`). Si el módulo es necesario en initrd (zfs raíz, nvidia en
  ciertas configs), el host puede no arrancar; se recupera con una generación
  anterior desde GRUB.
- **Fallo tardío:** compila sin error y falla en el arranque; no lo detecta
  `nix flake check`.
- **nvidia:** el módulo del kernel y el userland deben ser el mismo paquete;
  si no, X/Wayland no arranca aunque el sistema sí.
- **zfs:** si el módulo no coincide con el kernel que monta el pool raíz,
  el arranque queda roto.
- **Coste:** dos kernels completos en el store y en la caché, más tiempo de
  build y más superficie de actualización.
