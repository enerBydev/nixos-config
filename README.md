# Synaptic Dendritic Nix

Configuración NixOS totalmente modular para PC diaria, workstation, servidor local,
VPS y una malla Zero-Trust, construida con el patrón dendritic
(flake-parts + import-tree), Home Manager, nix-wrapper-modules y sops-nix.

**Estado:** pre-alpha / fundación. Aún no hay flake funcional; la documentación y el
plan son la fuente de verdad.

## Estructura

| Ruta | Contenido |
|---|---|
| `docs/public/` | Documentación del proyecto: qué hace, por qué y cómo se configura. |
| `docs/internal/` | Documentación de construcción: gobernanza, arquitectura, ADRs, blueprint y plan. |
| `modules/` | Módulos flake-parts (pendiente de crear). |
| `secrets/` | Secretos cifrados con sops (pendiente de crear). |

## Hosts objetivo

| Host | Rol |
|---|---|
| enerbypc | PC diaria: gaming y ofimática. |
| enerbydev | PC diaria + workstation de desarrollo. |
| enerbywork | Workstation full dev, local o remota. |
| enerbyservice | VPS declarativo de servicios. |
| enerbyvm | Entorno de pruebas en VM. |

## Entorno de pruebas

VM NixOS 26.11 accesible por SSH. Las credenciales no se versionan en el repo.

## Flujo de trabajo

Conventional Commits, ramas por Issue y releases con release-please.
Ver [CONTRIBUTING.md](CONTRIBUTING.md) y
[ADR-0018](docs/internal/02-decisions/ADR-0018-modelo-de-ramas-y-releases-con-tags-y-changelog.md).

## Verificación

`bash
bash docs/internal/tools/check-docs.sh
`
