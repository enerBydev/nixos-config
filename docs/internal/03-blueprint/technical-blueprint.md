---
status: preliminary
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: [ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0007, ADR-0008, ADR-0010, ADR-0011, ADR-0012]
---

# Blueprint técnico (preliminary)

## 1. Objetivo

Describir **cómo se materializa** la arquitectura: componentes, flujos, patrones de
código, riesgos y criterios de éxito. Es la antesala del plan de implementación.

## 2. Principios de diseño

1. Un módulo, una responsabilidad; una colección, un perfil.
2. Los datos fluyen hacia abajo: host → attr → feature/system → home.
3. Los paquetes se envuelven una vez y se consumen por nombre.
4. La pureza es una invariante, no un objetivo.
5. Todo lo que no se pueda verificar se marca y se abre como OQ.

## 3. Mapa de componentes

| Componente | Tecnología | Responsabilidad | ADR |
|---|---|---|---|
| Loader | import-tree | Descubrir y cargar módulos | ADR-0002 |
| Composición | flake-parts | Estructurar outputs | ADR-0003 |
| Wrappers | nix-wrapper-modules | Empaquetar apps con config | ADR-0003 |
| Paquetes | nixpkgs stable + unstable | Base y allowlist | ADR-0004 |
| Usuario | Home Manager (módulo NixOS) | Dotfiles y paquetes de usuario | ADR-0005 |
| Secretos | sops-nix + age | Cifrado por host | ADR-0006 |
| Caché | Attic | Reutilizar builds | ADR-0007 |
| Despliegue | Colmena / comin / nixos-rebuild | Aplicar por host | ADR-0008 |
| DNS | DNSControl | Zonas como código | ADR-0009 |
| Observabilidad | Prometheus/Grafana/Loki/Alloy | Métricas, logs, alertas | ADR-0010 |
| Estado | impermanence + restic | Reconstrucción y backup | ADR-0011 |
| Testing | flake check + runNixOSTest + nix-unit + namaka | Calidad | ADR-0012 |

## 4. Topología de flota (ejemplo)

`mermaid
flowchart LR
  subgraph Local
    D[daily: laptop]
    W[workstation]
  end
  subgraph OnPrem
    S[server: NAS/hypervisor]
  end
  subgraph Cloud
    V[vps]
  end
  subgraph Mesh
    H[(Headscale)]
    N1[nodo malla]
  end
  D & W & S & V --- N1 --- H
`

| Host | Perfil | Atributo | Despliegue | Root temporal |
|---|---|---|---|---|
| enerbypc | PC diaria: gaming y ofimática | desktop | nixos-rebuild | sí |
| enerbydev | PC diaria + workstation de desarrollo | desktop | Colmena | sí |
| enerbywork | Workstation full dev (local/remota/cloud) | workstation | push o pull | sí |
| enerbyservice | VPS declarativo de servicios | server | comin | sí |
| enerbyvm | Entorno de pruebas en VM | server mínimo | nixos-rebuild | sí |

## 5. Flujo de evaluación

`mermaid
flowchart TB
  F[flake.nix] --> IT[import-tree ./modules]
  IT --> FP[flake-parts]
  FP --> HOSTS[nixosConfigurations]
  FP --> MODS[nixosModules]
  FP --> WRAP[flake.wrappers]
  WRAP --> PKGS[packages por sistema]
  FP --> HM[Home Manager modules]
  FP --> CHECKS[checks]
  HOSTS --> NIXOS[NixOS system]
  HM --> NIXOS
  PKGS --> NIXOS
`

## 6. Flujo de despliegue

`mermaid
sequenceDiagram
  participant Dev as Operador
  participant Git as Git
  participant CI as CI + Attic
  participant Push as Colmena (LAN)
  participant Pull as comin (cloud/mesh)
  Dev->>Git: commit atómico (código + docs)
  Git->>CI: flake check + builds
  CI->>CI: push a Attic
  alt host alcanzable
    Dev->>Push: deploy por SSH
  else tras NAT / malla
    Git->>Pull: sondeo periódico
    Pull->>Pull: evalúa y despliega
  end
`

## 7. Flujo de secretos

`mermaid
flowchart LR
  S[(secrets/*.yaml cifrados)] --> NX[NixOS activation: sops-nix]
  S --> HM[Home Manager: sops-nix]
  K[Clave age por host o SSH key] --> NX
  K --> HM
  NX --> R[/run/secrets/]
  HM --> R
`

## 8. Flujo de backup

`mermaid
flowchart LR
  State[Datos persistentes] --> Snap[snapshot ZFS/btrfs]
  State --> Restic[restic]
  Snap --> Restic
  Restic --> Offsite[(offsite)]
  Offsite --> Test[restore test en VM]
`

## 9. Patrones de implementación

### 9.1 flake.nix mínimo

`nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    wrappers = { url = "github:nix-community/nix-wrapper-modules"; inputs.nixpkgs.follows = "nixpkgs"; };
    home-manager = { url = "github:nix-community/home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    sops-nix = { url = "github:Mic92/sops-nix"; inputs.nixpkgs.follows = "nixpkgs"; };
  };
  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
`

### 9.2 parts.nix

`nix
{ inputs, ... }: {
  imports = [ inputs.wrappers.flakeModules.default ];
  config.systems = [ "x86_64-linux" "aarch64-linux" ];
}
`

### 9.3 Feature con wrapper nativo

`nix
{ moduleWithSystem, ... }: {
  flake.wrappers.zsh = { pkgs, ... }: {
    package = pkgs.zsh;
    env.ZDOTDIR = ".";
  };
  flake.nixosModules.zsh = moduleWithSystem ({ self', ... }: {
    programs.zsh = { enable = true; package = self'.packages.zsh; };
  });
}
`

### 9.4 Home Manager

`nix
{ inputs, ... }: {
  flake.nixosModules.home = { ... }: {
    imports = [ inputs.home-manager.nixosModules.home-manager ];
    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;
    home-manager.users.enerby = { imports = [ ./users/enerby ]; };
  };
}
`

### 9.5 Check de host

`nix
{ self, lib, ... }: {
  perSystem = { system, ... }: {
    checks = lib.mapAttrs' (name: cfg:
      lib.nameValuePair "host-${name}" cfg.config.system.build.toplevel
    ) (lib.filterAttrs (_: cfg: cfg.config.nixpkgs.hostPlatform.system == system) self.nixosConfigurations);
  };
}
`

## 10. Riesgos

| ID | Riesgo | Impacto | Mitigación |
|---|---|---|---|
| RISK-001 | GC borra generación de rollback | Alto | `nix.gc.options = "--delete-generations +N"` |
| RISK-002 | Secreto de contraseña mal descifrado + mutableUsers=false | Alto | consola/root de respaldo; test de secrets |
| RISK-003 | TPM2 deja de abrir tras update de firmware | Alto | re-enrolar documentado; recovery key |
| RISK-004 | Mezclar instancias de kernel con ZFS/nvidia | Alto | regla de una instancia por host |
| RISK-005 | Backup sin restore probado | Alto | test automatizado |
| RISK-006 | Caché binaria comprometida | Medio | solo trusted-public-keys propias |
| RISK-007 | Deriva de unstable | Medio | allowlist + Renovate sin auto-merge |
| RISK-008 | Documentación desactualizada | Medio | check-docs + cambio atómico |

## 11. Criterios de éxito

- [ ] Todos los hosts construyen y arrancan en VM.
- [ ] Login de usuario y descifrado de secretos en VM.
- [ ] Wrappers ejecutan.
- [ ] CI verde con flake check y caché.
- [ ] Backup restaurado en un test real.
- [ ] Un host cloud desplegado por pull.
- [ ] Documentación sin enlaces roto y con ADRs vigentes.

## 12. Decisiones abiertas

Ver [open-questions.md](../04-planning/open-questions.md).
