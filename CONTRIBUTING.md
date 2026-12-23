# Contributing

Modelo de ramas y releases del proyecto (ADR-0018) documentado en el
submódulo privado `docs/`.

## Flujo

```mermaid
gitGraph
  commit id: "main vX.Y.Z"
  branch develop
  checkout develop
  commit id: "integración"
  branch issue/12-flake
  checkout issue/12-flake
  commit id: "sub-tarea A"
  branch task/12-a
  checkout task/12-a
  commit id: "fix A"
  checkout issue/12-flake
  merge task/12-a
  branch qa/12-flake
  checkout qa/12-flake
  commit id: "QA: tests y fixes"
  checkout issue/12-flake
  merge qa/12-flake
  checkout develop
  merge issue/12-flake
  checkout main
  merge develop id: "release vX.Y+1.Z"
```


1. Todo empieza en un **Issue**.
2. Rama `issue/<N>-slug` desde `develop`.
3. Subramas `task/<N>-slug` desde la rama del Issue; cada una mergea de vuelta a ella.
4. Rama temporal `qa/<N>-slug`: se prueban los cambios, se rompe, se fixea, se repite.
5. QA en verde → merge del Issue a `develop`.
6. Release PR de `develop` a `main` (release-please). Tag `vX.Y.Z` y CHANGELOG.
7. Back-merge de `main` a `develop`.
8. Hotfix: `hotfix/<N>-slug` desde `main` → `main` → tag → back-merge.

## Entorno de desarrollo

El devShell del flake trae las herramientas del proyecto (nixd, statix, deadnix,
nixfmt, treefmt, sops, restic, attic, promtool, jq, etc.):

```sh
nix develop        # shell efímero
# o con direnv (hay .envrc con "use flake"):
direnv allow       # una vez por checkout; luego entra solo al cd
```

## Formato y hooks

treefmt (nixfmt, statix y deadnix) se configura en `modules/dev/formatting.nix`.

- `nix fmt`: formatea todo el repo.
- `nix fmt -- --ci`: modo CI; falla si hay algo por formatear (treefmt
  reescribe los archivos y sale con código 1).
- git-hooks: el hook `treefmt` se declara en el mismo módulo y corre como parte
  de `nix flake check` (`checks.<system>.pre-commit`). También se puede lanzar
  a mano con `nix build .#checks.x86_64-linux.pre-commit`.

Antes de abrir una PR, ejecuta `nix fmt` y revisa que `nix flake check` pase.

## Commits

Conventional Commits: `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `ci`, `build`.
Ejemplo: `feat(hosts): add enerbyservice profile`.

## Pull requests

- Una PR por Issue (o por sub-tarea hacia la rama del Issue).
- Descripción con: qué cambia, Issue enlazado, cómo se probó.
- Checks obligatorios: docs, flake check y build de los hosts afectados.
- No se mergea con checks rojos ni con secretos en el diff.

## Releases

- `release-please` abre la PR de release en `main` con versión y CHANGELOG.
- Al mergear, crea el tag y el release de GitHub.
- Nunca se edita un tag publicado: se hace un release nuevo.

## Estilo

- Formato: `nix fmt` (treefmt: nixfmt, statix, deadnix).
- Documentación en el mismo commit que el cambio (convenciones en el submódulo privado `docs/`).
