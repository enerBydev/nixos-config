---
status: living
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: []
---

# Método y fuentes

## Método

- Transcripciones de la saga obtenidas con yt-dlp (subtítulos automáticos en inglés).
- Árbol de repos de referencia vía API de Forgejo (dendritic-tutorial, nixos, hyprland-dendritic).
- Análisis del stack repartido en 6 slices independientes, cada uno instruido para usar
  la nix-super-skill y verificar contra documentación oficial: nixos.org/manual,
  nix.dev, flake.parts, mynixos.com, nixos.wiki y repos upstream.
- Cada afirmación se etiqueta [V], [C], [O] o [?].

## Fuentes por dominio

### Núcleo Nix / flakes
- https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake
- https://nix.dev/manual/nix/latest/command-ref/conf-file
- https://nixos.org/releases

### Composición
- https://flake.parts
- https://github.com/vic/import-tree
- https://github.com/nix-community/haumea
- https://github.com/nix-community/namaka
- https://nix-community.github.io/nix-unit
- https://nix-community.github.io/nix-wrapper-modules/

### Home Manager y secretos
- https://home-manager.dev/manual/unstable/options/nixos/home-manager.html
- https://nix-community.github.io/home-manager/nix-flakes/nixos.html
- https://github.com/Mic92/sops-nix
- https://github.com/getsops/sops
- https://github.com/Mic92/ssh-to-age
- https://wiki.nixos.org/wiki/Comparison_of_secret_managing_schemes

### Hosts, hardware, provisioning
- https://github.com/NixOS/nixos-hardware
- https://github.com/nix-community/nixos-facter
- https://wiki.nixos.org/wiki/Full_Disk_Encryption
- https://nix.dev/tutorials/nixos/provisioning-remote-machines
- https://github.com/nix-community/nixos-generators
- https://terranix.org/

### Despliegue, caché, CI
- https://github.com/nix-community/colmena
- https://github.com/nlewo/comin
- https://serokell.io/blog/deploy-rs-nix
- https://docs.attic.rs/tutorial.html
- https://discourse.nixos.org/t/end-of-life-for-the-free-tier-of-the-magic-nix-cache/59306
- https://github.com/Mic92/nix-fast-build

### Observabilidad y red
- https://grafana.com/docs/alloy/latest/set-up/migrate/from-promtail
- https://nixos.org/manual/nixos/unstable/options
- https://github.com/juanfont/headscale
- https://github.com/numtide/srvos
- https://github.com/Sporif/quadlet-nix

### Estado, testing, DX y builders
- https://github.com/nix-community/impermanence
- https://nixos.org/manual/nixos/stable/options
- https://github.com/NixOS/nixpkgs/blob/master/doc/build-helpers/testers.chapter.md
- https://github.com/NixOS/nixfmt
- https://pyproject-nix.github.io/uv2nix
- https://github.com/ipetkov/crane

## Correcciones al listado inicial

| Premisa inicial | Hallazgo |
|---|---|
| Haumea como loader de modules/ | Redundante con import-tree; Haumea solo para árboles auxiliares o vía namaka. |
| Magic Nix Cache | Descontinuado y free tier terminado en 2025. |
| promtail | EOL en marzo 2026; usar Grafana Alloy. |
| mavenix | Repo upstream no encontrado (404); usar Maven de nixpkgs o gradle2nix. |
| Quadlet como opción NixOS | No existe virtualisation.quadlet en unstable; se usa quadlet-nix (flake externo). |
| nix2container en nixpkgs | No verificado en la revisión; usar su flake/overlay. |
| terranix como alternativa a OpenTofu | Es capa de autoría que genera JSON; no sustituye al motor. |
| nixpkgs#crane | Es go-containerregistry, no el crane de Rust (ipetkov/crane). |
| Vector | Descartado: no hay pipeline complejo; Alloy cubre la ingesta. |

## Limitaciones

- No se pudo usar nixos-option en esta sesión (binario ausente): la verificación de opciones se hizo contra el manual y el árbol de nixpkgs.
- Algunas páginas no fueron legibles por fetch (release notes de NixOS), así que nixos-26.11 quedó como NO VERIFICADO.
- Las versiones y estados de mantenimiento cambian: re-verificar cada fuente en el momento de implementar.
- Las transcripciones automáticas contienen errores (Nix → "NYX", Hyprland → "Hyperland"), lo que se tuvo en cuenta al resumir.
