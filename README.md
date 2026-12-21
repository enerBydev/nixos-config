# Synaptic Dendritic Nix

Configuración NixOS personal, declarativa y reproducible para varias máquinas,
construida con el patrón dendritic: flake-parts + import-tree, Home Manager como
módulo de NixOS, nix-wrapper-modules y sops-nix.

**Estado: pre-alpha.** La base evalúa y el host de pruebas `enerbyvm` construye,
pero las interfaces, la estructura y los hosts cambian sin aviso. La
documentación de este repositorio forma parte del diseño; no es el manual de un
producto terminado.

## Qué es

Un único repositorio Nix que describe, para cada máquina:

- el sistema NixOS (arranque, red, usuarios, locale, paquetes del sistema);
- la capa de usuario con Home Manager (shell, editores, herramientas);
- las aplicaciones empaquetadas con su configuración mediante wrappers;
- los secretos cifrados que cada host necesita.

El resultado de cada host es un cierre NixOS completo: sistema y usuario se
construyen juntos, se despliegan juntos y se revierten juntos.

## Por qué

- **Una sola fuente para todos los hosts.** La PC diaria, la workstation, el VPS
  y la VM comparten contratos y módulos; no hay configuraciones copiadas.
- **Reproducible y reversible.** El lockfile fija las entradas y cada despliegue
  crea una generación a la que se puede volver.
- **Modular de verdad.** Añadir un host o una capacidad no obliga a editar los
  hosts existentes.
- **Declarativo hasta el final.** Lo que no está en el repositorio no debería
  existir en la máquina.
- **Secretos fuera del texto plano.** Solo se versionan archivos cifrados; las
  claves viven en cada host.

## Stack

| Pieza | Papel |
|---|---|
| NixOS 26.11 | Sistema operativo base. |
| flake-parts | Estructura del flake en módulos pequeños. |
| import-tree | Carga automática de todo `modules/`; sin listas de imports. |
| Home Manager | Configuración del usuario, integrada en NixOS. |
| nix-wrapper-modules | Programas empaquetados con su configuración y dependencias. |
| sops-nix | Secretos cifrados en el repositorio, descifrados al activar. |
| COSMIC | Escritorio en los hosts gráficos. |
| zsh | Shell del usuario. |
| btrfs | Almacenamiento con subvolúmenes y snapshots. |

## Hosts

| Host | Rol | Estado |
|---|---|---|
| enerbypc | PC diaria: gaming y ofimática. | Objetivo |
| enerbydev | PC diaria + workstation de desarrollo. | Objetivo |
| enerbywork | Workstation full dev, local o remota. | Objetivo |
| enerbyservice | VPS declarativo de servicios. | Objetivo |
| enerbyvm | Entorno de pruebas en VM. | Definido en el repo |

Solo `enerbyvm` existe hoy como configuración; el resto son objetivos de
diseño. Detalle en [docs/public/hosts.md](docs/public/hosts.md).

## Estructura

| Ruta | Contenido |
|---|---|
| `flake.nix` | Inputs y punto de entrada (`mkFlake` + `import-tree`). |
| `modules/` | Todo el sistema, un módulo flake-parts por archivo `.nix`. |
| `docs/public/` | Documentación para quien usa o configura el proyecto. |
| `docs/internal/` | Documentación de construcción: arquitectura, decisiones y plan. |
| `secrets/` | Secretos cifrados con sops (previsto). |

## Cómo empezar

Requisitos: Linux con Nix y flakes habilitados. Para inspeccionar el flake:

```bash
nix flake show
nix flake check --no-build
```

Para construir el host de pruebas sin tocar el sistema:

```bash
nix build .#nixosConfigurations.enerbyvm.config.system.build.toplevel
```

La guía completa está en
[docs/public/getting-started.md](docs/public/getting-started.md).

## Documentación

- [Arquitectura](docs/public/architecture.md): cómo se compone el sistema.
- [Primeros pasos](docs/public/getting-started.md): requisitos y comandos.
- [Configuración](docs/public/configuration.md): cómo se organiza y se edita.
- [Hosts](docs/public/hosts.md): qué máquina es qué y qué políticas comparte.

## Contribuir

Ramas por issue, Conventional Commits y releases con tag. El flujo completo
está en [CONTRIBUTING.md](CONTRIBUTING.md).

## Verificación

```bash
bash docs/internal/tools/check-docs.sh
```