---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Configuration

> **En construcción.** La estructura final se define en la fase R1/R2.

## Organización prevista

`
modules/
├── hosts/      un directorio por host
├── attrs/      perfiles (desktop, workstation, server)
├── system/     configuración del sistema operativo
├── features/   aplicaciones y servicios
└── home/       módulos de Home Manager
`

## Convenciones

- Cada carpeta tiene un `default.nix` como punto de entrada.
- El nombre de la carpeta coincide con el nombre del módulo.
- Los archivos que no son módulos se prefijan con `_`.
- Un host declara qué perfil usa; el perfil agrupa módulos.

## Añadir un host (previsto)

1. Crear `modules/hosts/<host>/default.nix`.
2. Añadir `hardware.nix` generado para ese host.
3. Elegir un perfil de `modules/attrs/`.
