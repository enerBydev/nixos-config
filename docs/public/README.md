---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Synaptic Dendritic Nix: documentación pública

Esta carpeta explica el proyecto a quien lo usa o lo configura: qué hace, por
qué, y cómo trabajar con él. La documentación de construcción (arquitectura
interna, decisiones y plan) vive en `docs/internal/`.

El proyecto está en **pre-alpha**: estas guías describen tanto lo que ya
funciona (`enerbyvm`) como el diseño objetivo del resto.

## Índice

| Documento | Para qué |
|---|---|
| [Arquitectura](architecture.md) | Cómo se compone el sistema por capas. |
| [Primeros pasos](getting-started.md) | Requisitos, comandos y tests. |
| [Configuración](configuration.md) | Cómo se organiza el repo y se añade un módulo o host. |
| [Hosts](hosts.md) | Qué máquina es qué y qué políticas comparten. |
| [Runbooks](runbooks/README.md) | Desplegar, revertir, recuperar, rotar secretos e instalar hosts. |