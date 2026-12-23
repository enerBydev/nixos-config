---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Arquitectura

Synaptic Dendritic Nix describe un NixOS completo con un solo repositorio. La
idea central es que **todo es un módulo**: el sistema operativo, el escritorio,
la shell, los programas empaquetados, los secretos y cada host. El flake solo
los reúne.

## Vista general

```mermaid
flowchart BT
  HW[Hardware, VM o nube] --> OS[NixOS]
  OS --> SYS[Módulos de sistema]
  OS --> HM[Home Manager]
  SYS --> FEAT[Features y wrappers]
  HM --> FEAT
  FEAT --> PROF[Perfiles]
  PROF --> HOST[Hosts]
  HOST --> OUT[Salidas del flake]
```

La regla va en una sola dirección: los hosts dependen de perfiles, los perfiles
de features y las features de módulos de sistema. Nunca al revés. Un feature no
sabe en qué máquina se usa.

## Composición dendritic

`flake.nix` no enumera módulos. Declara las entradas y delega:

```nix
outputs = inputs:
  inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
```

`import-tree` recorre `modules/` e importa todos los archivos `.nix` como
módulos flake-parts. La convención es:

- una carpeta es un atributo (`modules/system/core/` → módulo `core`);
- `default.nix` es el punto de entrada de la carpeta;
- los archivos que empiezan por `_` **no** se importan automáticamente (por
  ejemplo, el hardware de un host);
- los sidecars (configuraciones, assets, secretos cifrados) viven junto a su
  módulo.

Esto elimina las listas de imports y permite añadir un módulo creando un archivo
en el lugar correcto.

## Tipos de módulos

| Tipo | Para qué | Ejemplos |
|---|---|---|
| Sistema | Configuración del sistema operativo. | `boot`, `network`, `user`, `locale`, `nix` |
| Feature | Capacidad concreta, de sistema o de usuario. | zsh, escritorio, secretos |
| Wrapper | Programa empaquetado con flags, entorno y archivos. | wrappers de `nix-wrapper-modules` |
| Home | Capa de usuario con Home Manager. | usuario `enerby`, integraciones de zsh |
| Perfil | Agrupa features para un propósito. | escritorio, workstation, servidor |
| Host | Instancia un `nixosConfiguration`. | `enerbyvm` |
| Check | Builds y tests de los hosts. | build del toplevel, test de VM |

## Perfiles

Un perfil agrupa módulos para un propósito y se consume como
`self.nixosModules.<perfil>`. El perfil de servidor vive en
`modules/attrs/server/default.nix`:

| Perfil | Módulos | Para qué |
|---|---|---|
| `server` | `core`, `network`, `cache`, `sops`, `homeManager`, `monitoring`, `atticd`, `backup`, `impermanence` | Nodo sin escritorio: base del sistema, red y SSH, caché binaria, secretos, usuario, observabilidad, backups e impermanencia. |

No incluye COSMIC, Firefox ni features de escritorio. El perfil solo importa
capacidades: los `my.*.enable` (sops, monitoring, atticd, backup,
impermanencia) los decide el host que lo consume. `srvos` no se usa como base:
`core` y `network` ya cubren lo que aportaría su módulo de servidor, y sería
una entrada más que mantener frente a nixpkgs 26.11.

El perfil tampoco fija la identidad ni el disco de arranque del host:

| El perfil impone | El host define |
|---|---|
| `networking.hostName = config.my.networking.hostName`. | `my.networking.hostName` (default `"nixos"`). |
| `boot.loader.grub.enable = true`. | `my.boot.grubDevice` (sin default). Si queda vacío no se define `boot.loader.grub.device` y la aserción de GRUB falla al construir salvo que el host use EFI. |

`enerbyvm` fija `my.networking.hostName = "enerbyvm"` y
`my.boot.grubDevice = "/dev/vda"`. Un host nuevo debe declarar ambos en su
`default.nix` en lugar de heredar los valores de la VM.

## Capas del sistema

1. **Plataforma.** Solo Linux. `x86_64-linux` es obligatorio y `aarch64-linux`
   opcional para cloud/ARM. No hay WSL ni macOS.
2. **Sistema.** NixOS 26.11: arranque, locale, usuarios, ajustes de Nix y red.
3. **Usuario.** Home Manager se importa como módulo de NixOS, así que sistema y
   usuario comparten `pkgs` y forman un único cierre.
4. **Escritorio.** COSMIC en hosts gráficos; servidores y nodos de malla van sin
   entorno gráfico.
5. **Secretos.** sops-nix descifra en la activación; las claves viven en el host
   y no en el repositorio.
6. **Operación (objetivo).** Caché binaria, despliegue push o pull, malla
   Zero-Trust y observabilidad.

## Salidas del flake

| Salida | Uso |
|---|---|
| `nixosConfigurations` | Sistemas completos por host. |
| `nixosModules` | Módulos reutilizables (core, red, usuario, HM...). |
| `homeModules` | Configuración de usuario reutilizable. |
| `wrappers` / `wrapperModules` | Paquetes envueltos por nix-wrapper-modules. |
| `checks` | Build de cada host y tests de VM. |
| `packages`, `devShells`, `formatter` | Previstas; aún no definidas. |

Hoy el flake instancia `enerbyvm` y `enerbyservice` (solo build). Las demás
salidas existen como módulos reutilizables.

## Propiedades que se buscan

- **Atomicidad.** NixOS y Home Manager se activan juntos.
- **Reversibilidad.** Cada cambio crea una generación; el lockfile fija el mundo.
- **Pureza.** Nada depende de rutas fuera de git ni de `--impure`.
- **Seguridad.** Secretos cifrados, SSH endurecido y firewall activo.
- **Portabilidad.** Un host local, uno de escritorio y uno cloud comparten contratos.
- **Recuperabilidad.** Backups con prueba de restauración.
- **Observabilidad.** Métricas, logs y alertas declarados como código.

## Estado actual

Pre-alpha: la evaluación del flake pasa y `enerbyvm` construye, pero faltan
perfiles, features, secretos, despliegue y los demás hosts. La documentación de
construcción vive en `docs/internal/`.