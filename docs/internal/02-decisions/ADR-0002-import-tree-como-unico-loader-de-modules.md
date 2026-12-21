---
id: ADR-0002
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0002: import-tree como único loader de modules/

## Contexto

El patrón dendritic necesita importar todo el árbol de módulos sin rutas individuales. El stack inicial proponía Haumea con observabilidad propia (tree.json, tryEval por archivo, namaka, nix-unit). Haumea es un loader genérico de árboles de archivos a attrsets; import-tree es un cargador específico que devuelve una expresión de módulos para flake-parts. Usar ambos sobre `modules/` significa dos convenciones y doble carga.

## Decisión

import-tree es el único loader de `modules/`. Haumea no se usa como loader. namaka MAY usarse para snapshots (usa Haumea internamente) y Haumea MAY usarse solo en árboles auxiliares de datos, nunca sobre `modules/`.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Solo Haumea | Habría que escribir el wiring a flake-parts y una convención paralela al patrón; pierde el path-agnostic de import-tree. |
| Haumea + import-tree | Doble carga del mismo árbol y dos convenciones de nombres/exclusión. |
| import-tree (elegido) | Carga única, convención única, integración directa con flake-parts. |

## Consecuencias

**Positivas**: una sola convención, path-agnostic, menos superficie. **Negativas**: se renuncia a los matchers de Haumea sobre módulos; la observabilidad se cubre con namaka/nix-unit. **Neutrales**: el prefijo `_` sigue siendo la convención de exclusión de import-tree.

## Evidencia y fuentes

[V] https://github.com/nix-community/haumea · [V] https://github.com/vic/import-tree · [V] https://github.com/nix-community/namaka

## Seguimiento

Si se quiere un manifiesto `tree.json` propio, abrir OQ y evaluarlo como script auxiliar, no como loader.
