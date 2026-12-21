---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Configuración

Este repositorio se configura **componiendo módulos**, no editando un
`configuration.nix` gigante. Un host es una lista de módulos; cada módulo
declara opciones de NixOS, de Home Manager o salidas del flake.

> Pre-alpha: la estructura de abajo es la vigente para `enerbyvm`. Perfiles,
> features y secretos aún se están trasladando a sus carpetas definitivas.

## Árbol actual

```
modules/
├── parts.nix                  # sistemas soportados e imports del ecosistema
├── hosts/
│   └── enerbyvm/
│       ├── default.nix        # instancia nixosConfigurations.enerbyvm
│       ├── _hardware-configuration.nix
│       └── system.nix         # configuración propia del host
├── system/
│   ├── core/                  # boot, locale, nix, user
│   └── network/               # hostname, NetworkManager, SSH, firewall
├── home/                      # Home Manager como módulo NixOS
│   └── users/enerby/
└── checks/                    # build por host y test de VM
```

## Reglas de organización

1. **Un archivo `.nix` es un módulo flake-parts**, salvo que empiece por `_`.
2. **Carpeta = atributo.** El módulo de `modules/system/core/` se llama `core`
   y su entrada es `default.nix`.
3. **Sin imports relativos entre módulos.** `import-tree` ya carga el árbol.
4. **Sidecars junto al módulo:** una config, un asset o un secreto cifrado vive
   al lado de quien lo usa.
5. **Hardware del host, del host.** El archivo generado por
   `nixos-generate-config` se versiona por máquina y se prefija con `_` para que
   no se importe solo.
6. **Identificadores en inglés, prosa en español**, archivos en kebab-case.

## Cómo se compone un host

`enerbyvm` hoy se declara así:

```nix
flake.nixosConfigurations.enerbyvm = inputs.nixpkgs.lib.nixosSystem {
  modules = [
    ./_hardware-configuration.nix
    self.nixosModules.enerbyvmSystem
    self.nixosModules.homeManager
    self.nixosModules.core
    self.nixosModules.network
  ];
};
```

La lista es el contrato del host: qué módulos entran y en qué orden. Un módulo
puede existir en el flake sin estar en ningún host; `import-tree` lo carga, pero
no lo conecta.

## Añadir una feature

1. Crear `modules/features/<nombre>/default.nix`.
2. Exportarla como módulo de sistema y, si aplica, de usuario:

   ```nix
   { ... }: {
     flake.nixosModules.myfeature = { pkgs, ... }: {
       environment.systemPackages = [ pkgs.hello ];
     };
     flake.homeModules.myfeature = { ... }: {
       programs.zsh.enable = true;
     };
   }
   ```

3. Añadirla a los hosts (o perfiles) que la necesiten.

## Añadir un host

1. Crear `modules/hosts/<host>/default.nix`.
2. Generar y versionar `_hardware-configuration.nix` para esa máquina.
3. Componer la lista de módulos: core, red, Home Manager, escritorio si aplica.
4. Elegir el perfil cuando exista (`desktop`, `workstation`, `server`).
5. Construir y probar. Los checks por host se generan automáticamente para cada
   `nixosConfiguration`.

## Perfiles

Un perfil (o *attr*) es una lista de coincidencias que agrupa features por
propósito: escritorio, workstation, servidor. Un host declara perfil y extras.
Hoy `enerbyvm` compone los módulos directamente; los perfiles llegarán al
consolidar la estructura.

## Secretos

- Solo se versionan archivos cifrados (sops + age).
- Las claves privadas viven en cada host, nunca en git.
- Prohibido en el repositorio y en la documentación: contraseñas, tokens, claves
  privadas, IPs privadas o cualquier valor secreto en claro.
- Los secretos comunes y por host se separan por archivo y por reglas de cifrado.

## Comandos útiles

```bash
nix flake show                     # ver salidas
nix flake check --no-build         # evaluar sin construir
nix build .#nixosConfigurations.enerbyvm.config.system.build.toplevel
nix build .#checks.x86_64-linux.vm-enerbyvm   # test de VM
sudo nixos-rebuild switch --flake .#enerbyvm  # aplicar en el host
bash docs/internal/tools/check-docs.sh        # validar documentación
```

El formateo (`nix fmt`) todavía no está expuesto por el flake.