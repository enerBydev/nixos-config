---
status: living
version: 0.1.4
updated: 2026-12-21
owner: enerby
---

# Registro de ADRs

| ID | Decisión | Estado |
|---|---|---|
| [ADR-0001](ADR-0001-docs-as-code-y-adrs-como-fuente-de-verdad.md) | Docs-as-code y ADRs como fuente de verdad | accepted |
| [ADR-0002](ADR-0002-import-tree-como-unico-loader-de-modules.md) | import-tree como único loader de modules/ | accepted |
| [ADR-0003](ADR-0003-flake-parts-integracion-nativa-de-nix-wrapper-modules.md) | flake-parts + integración nativa de nix-wrapper-modules | accepted |
| [ADR-0004](ADR-0004-dos-instancias-de-nixpkgs-sin-follows-entre-ellas.md) | Dos instancias de nixpkgs, sin follows entre ellas | accepted |
| [ADR-0005](ADR-0005-home-manager-como-modulo-nixos-con-useglobalpkgs.md) | Home Manager como módulo NixOS con useGlobalPkgs | accepted |
| [ADR-0006](ADR-0006-sops-nix-age-como-unico-sistema-de-secretos.md) | sops-nix + age como único sistema de secretos | accepted |
| [ADR-0007](ADR-0007-attic-como-cache-binaria-principal.md) | Attic como caché binaria principal | accepted |
| [ADR-0008](ADR-0008-despliegue-push-o-pull-segun-el-host.md) | Despliegue push o pull según el host | accepted |
| [ADR-0009](ADR-0009-dns-como-codigo-con-dnscontrol.md) | DNS como código con DNSControl | superseded |
| [ADR-0010](ADR-0010-observabilidad-grafana-alloy-sin-vector-ni-matrix.md) | Observabilidad: Grafana + Alloy, sin Vector ni Matrix | accepted |
| [ADR-0011](ADR-0011-impermanence-restic-y-test-de-restore-obligatorio.md) | Impermanence, restic y test de restore obligatorio | accepted |
| [ADR-0012](ADR-0012-estrategia-de-testing-en-tres-niveles.md) | Estrategia de testing en tres niveles | accepted |
| [ADR-0013](ADR-0013-nixpkgs-review-fuera-de-alcance.md) | nixpkgs-review fuera de alcance | accepted |
| [ADR-0014](ADR-0014-adoptar-enebydev-nixos-config-y-migrarlo-a-flake-dendritic.md) | Adoptar enebydev/nixos-config como repo del proyecto y migrarlo a flake dendritic | accepted |
| [ADR-0015](ADR-0015-cosmic-como-escritorio-objetivo-y-hyprland-descartado.md) | COSMIC como escritorio objetivo y Hyprland descartado | accepted |
| [ADR-0016](ADR-0016-solo-plataformas-linux.md) | Solo plataformas Linux | accepted |
| [ADR-0017](ADR-0017-perfil-de-almacenamiento-btrfs-swap-e-hibernacion.md) | Perfil de almacenamiento: btrfs, swap e hibernación | accepted |
| [ADR-0018](ADR-0018-modelo-de-ramas-y-releases-con-tags-y-changelog.md) | Modelo de ramas y releases con tags y changelog | accepted |
| [ADR-0019](ADR-0019-dns-como-codigo-evaluacion-octodns-frente-a-dnscontrol.md) | DNS como código: evaluación octoDNS frente a DNSControl | accepted |
| [ADR-0020](ADR-0020-openbao-como-kms-oidc-para-secretos-de-ci.md) | OpenBao como KMS/OIDC para secretos de CI | accepted |

## Convención

- Un ADR aceptado no se edita para cambiar la decisión: se crea uno nuevo y el anterior pasa a `superseded`.
- Las decisiones reversibles menores se registran en la [matriz del stack](../03-blueprint/stack-matrix.md) sin ADR propio.
- Estado `proposed` = pendiente de aprobación; `rejected` = evaluado y descartado.
