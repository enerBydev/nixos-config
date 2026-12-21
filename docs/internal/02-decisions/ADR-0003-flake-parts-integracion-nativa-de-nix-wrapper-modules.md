---
id: ADR-0003
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0003: flake-parts + integración nativa de nix-wrapper-modules

## Contexto

En la saga de Adumh00man los wrappers se construyen a mano con `wrapPackage` dentro de `perSystem`. nix-wrapper-modules ya expone un módulo flake-parts (`flakeModules.default`) que registra `flake.wrappers`, `flake.wrapperModules` y genera `packages.<sistema>.<nombre>`. Mantener el patrón manual duplica lógica y desaprovecha el ecosistema.

## Decisión

Se importa `inputs.wrappers.flakeModules.default` en `modules/parts.nix`. Los wrappers se declaran en `flake.wrappers.<nombre>`; los paquetes se consumen desde `packages.<sistema>.<nombre>`. Se controla qué se construye con `perSystem.wrappers.packages` y `control_type`. El módulo NixOS/HM que instala el paquete vive en el mismo feature.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| wrapPackage manual (saga) | Más código, más errores, sin outputs de módulo reutilizables. |
| Wrapper distinto por host | Duplica la definición y rompe la invariante de un paquete por wrapper. |
| Solo en Home Manager | Pierde el uso a nivel sistema (servicios, login shell). |

## Consecuencias

**Positivas**: integración nativa, paquetes y módulos en el mismo flake, override por módulo. **Negativas**: acoplamiento a la API del flake module; hay que fijarla en el lock y actualizarla con PRs. 
**Neutrales**: todos los wrappers se construyen por defecto; se limita con `wrappers.packages`.

## Evidencia y fuentes

[V] https://nix-community.github.io/nix-wrapper-modules/ · [V] parts.nix del repo upstream (expone `flakeModules.wrappers` y `default`).

## Seguimiento

Documentar la convención de nombres: wrapper, paquete y módulo comparten nombre.
