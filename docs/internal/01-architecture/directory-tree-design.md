---
status: draft
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: [ADR-0002, ADR-0003, ADR-0005]
---

# Diseño del árbol de directorios

## 1. Principios

- Un archivo `.nix` = un módulo flake-parts (salvo prefijo `_`).
- Carpeta = atributo; `default.nix` = punto de entrada.
- Sidecars (configs, assets, secrets) viven junto a su módulo.
- Sin rutas relativas entre módulos: import-tree resuelve.
- El hardware config es del host, no global.

## 2. Árbol del repo


```
nixos-config/                    # enebydev/nixos-config
├── flake.nix                    # inputs + mkFlake + import-tree
├── flake.lock
├── .sops.yaml                   # reglas de cifrado por path/host
├── .envrc                       # use flake
├── README.md
├── modules/
│   ├── parts.nix                # systems, imports del ecosistema
│   ├── hosts/
│   │   ├── daily/
│   │   │   ├── default.nix      # nixosConfiguration "daily"
│   │   │   ├── hardware.nix     # generado y versionado
│   │   │   └── host.nix         # hostname, usuarios, extras
│   │   ├── workstation/
│   │   ├── server/
│   │   └── vps/
│   ├── attrs/
│   │   ├── desktop/default.nix
│   │   ├── workstation/default.nix
│   │   ├── server/default.nix
│   │   └── mesh-node/default.nix
│   ├── system/
│   │   ├── core/
│   │   │   ├── default.nix      # colección core
│   │   │   ├── boot.nix
│   │   │   ├── user.nix
│   │   │   ├── locale.nix
│   │   │   ├── nix.nix
│   │   │   └── hardware.nix
│   │   ├── network/default.nix
│   │   ├── audio/default.nix
│   │   ├── theming/default.nix
│   │   └── secrets/default.nix
│   ├── features/
│   │   ├── zsh/{default.nix,zshrc}
│   │   ├── hyprland/{default.nix,hyprland.lua}
│   │   ├── sops/{default.nix,secrets.yaml}
│   │   └── ...
│   ├── home/
│   │   ├── default.nix          # integración HM
│   │   ├── users/enerby/default.nix
│   │   └── features/{zsh,git,neovim}/default.nix
│   ├── checks/
│   │   ├── default.nix          # checks de hosts y wrappers
│   │   └── vm-tests.nix
│   └── dev/
│       ├── devshell.nix
│       └── formatting.nix
├── secrets/
│   ├── common.yaml
│   └── hosts/daily.yaml
└── docs/                        # este sistema de documentación
```



## 3. Ejemplo de flake.nix

```nix
{
  description = "Synaptic Dendritic Nix";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    wrappers = {
      url = "github:nix-community/nix-wrapper-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
```

## 4. Ejemplo de host

```nix
# modules/hosts/daily/default.nix
{ self, inputs, ... }: {
  flake.nixosConfigurations.daily = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.nixosModules; [
      dailyConfiguration
      desktop
    ];
  };
}
```

## 5. Ejemplo de feature con wrapper nativo

```nix
# modules/features/zsh/default.nix
{ moduleWithSystem, ... }: {
  flake.wrappers.zsh = { pkgs, ... }: {
    package = pkgs.zsh;
    env.ZDOTDIR = ".";
  };

  flake.nixosModules.zsh = moduleWithSystem ({ self', ... }: {
    programs.zsh = {
      enable = true;
      package = self'.packages.zsh;
    };
  });
}
```

## 6. Reglas de ubicación

| Qué es | Dónde va | Prefijo `_` si... |
|---|---|---|
| Módulo flake-parts | `modules/` | no |
| Hardware config de host | `modules/hosts/<h>/hardware.nix` | sí, si no debe importarse automáticamente |
| Secreto cifrado | junto al feature o `secrets/` | sí (no es módulo Nix) |
| Asset (imagen, css, conf) | junto al feature | sí |
| Test VM | `modules/checks/` | no |
| Script auxiliar | `tools/` | n/a |

## 7. Convenciones de nombres

- Hosts: minúsculas, sin espacios (`daily`, `server`, `vps`).
- Módulos: el nombre del módulo en `default.nix` coincide con la carpeta.
- Wrappers y paquetes: mismo nombre que el módulo que los instala.
- Sin abreviaturas ambiguas; inglés para identificadores.

## 8. Árbol de esta documentación

```
docs/
├── README.md
├── 00-governance/
├── 01-architecture/
├── 02-decisions/
├── 03-blueprint/
├── 04-planning/
├── 05-research/
├── templates/
└── tools/
```
