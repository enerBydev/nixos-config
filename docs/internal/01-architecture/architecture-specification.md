---
status: preliminary
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: [ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006]
---

# Architecture Specification

Lenguaje normativo RFC 2119: **MUST** (obligatorio), **SHOULD** (recomendado),
**MAY** (permitido). Cada requisito tiene ID estable.

## SPEC-01. Alcance y conformidad

Esta especificación define los contratos estructurales del proyecto. Un cambio
en cualquier cláusula **MUST** tramitarse como ADR o *spec change* aprobado.
Un host es conforme si cumple todas las cláusulas **MUST** aplicables.

## SPEC-02. Invariantes

| ID | Invariante |
|---|---|
| INV-01 | El flake **MUST** evaluar en pureza, sin `--impure`. |
| INV-02 | **MUST** existir un único loader de `modules/`: import-tree. |
| INV-03 | Cada archivo `.nix` bajo `modules/` **MUST** ser un módulo flake-parts válido, salvo los prefijados con `_`. |
| INV-04 | Home Manager **MUST** compartir la instancia de nixpkgs del sistema en hosts NixOS. |
| INV-05 | **MUST** existir un único sistema de secretos: sops-nix. |
| INV-06 | Ningún paquete **MUST** definirse dos veces: un wrapper, un paquete. |
| INV-07 | Todo host **MUST** construirse con `nix build .#nixosConfigurations.<host>.config.system.build.toplevel`. |
| INV-08 | Ningún host **MUST** depender de archivos no rastreados por git. |
| INV-09 | Un módulo **MUST NOT** importar un host ni un atributo. |
| INV-10 | Las claves privadas **MUST NOT** estar en el store ni en git. |

## SPEC-03. Capas y reglas de dependencia

`mermaid
flowchart BT
  L0[L0 Plataforma: nixpkgs, inputs] --> L1[L1 Sistema: modules/system]
  L1 --> L2[L2 Usuario: modules/home]
  L1 --> L3[L3 Features: modules/features]
  L2 --> L3
  L3 --> L4[L4 Atributos: modules/attrs]
  L4 --> L5[L5 Hosts: modules/hosts]
`

- L5 MAY importar L4, L3, L1.
- L4 MAY importar L3, L1.
- L3 MAY importar L1 y L2 (nunca L4/L5).
- L2 MAY importar L1 (nunca L4/L5).
- L1 MUST NOT importar L2–L5.
- Las colecciones (*matching lists*) MUST NOT importarse junto a uno de sus hijos en el mismo host (doble definición).

## SPEC-04. Contratos de módulos

| Tipo | Obligatorio | Prohibido |
|---|---|---|
| Host (`modules/hosts/<h>`) | `default.nix` que define `flake.nixosConfigurations.<h>`; hardware propio; identidad del host | Lógica de feature duplicada |
| Atributo | Agrupar por perfil con `imports`; config común del perfil | Conocer un host concreto |
| System | Opciones del sistema operativo | Paquetes de usuario / dotfiles |
| Feature | Wrapper + módulo NixOS/HM + opciones propias | Definir un host |
| Home | Módulos HM de usuario | Hardware/boot/servicios de sistema |
| Wrapper | `flake.wrappers.<n>` con `package` definido | Instalar paquetes fuera de Nix |

## SPEC-05. Contrato de outputs

El flake MUST exponer: `nixosConfigurations.<host>`, `nixosModules.<n>`,
`homeModules.<n>` (si hay HM standalone), `wrappers.<n>` y `packages.<sys>.<n>`
(generados por nwm), `checks.<sys>.<n>`, `devShells.<sys>.default`,
`formatter.<sys>`. SHOULD exponer `templates` o `lib` auxiliares.

## SPEC-06. Instancias de nixpkgs

- Dos instancias como máximo: `nixpkgs` (stable) y `nixpkgs-unstable`.
- `nixpkgs-unstable` MUST NOT seguir a `nixpkgs`.
- El sistema, servidores y producción MUST usar stable.
- Un paquete de unstable MUST estar en la allowlist explícita del host o del devshell.
- Kernel y módulos out-of-tree MUST venir de la misma instancia.
- Los overlays MUST ser puros, documentados y no reemplazar paquetes del core sin ADR.

## SPEC-07. Home Manager

- En hosts NixOS: módulo `home-manager.nixosModules.home-manager` con `useGlobalPkgs = true` y `useUserPackages = true`.
- `home-manager.inputs.nixpkgs.follows = "nixpkgs"` MUST estar fijado.
- Standalone MAY existir solo para desarrollo o hosts no-NixOS.
- Los módulos HM MUST vivir en `modules/home/` y no contener hardware/boot.
- Regla de propiedad: NixOS es dueño de la cuenta (`users.users.*`), el shell de login (`users.users.<u>.shell`, `programs.zsh.enable`), servicios, boot y hardware; Home Manager es dueño de dotfiles, integraciones de shell interactivo y paquetes de usuario.
- Un programa MUST tener una sola fuente de configuración. Si se define en ambas capas, la duplicación MUST documentarse con su motivo (p. ej. zsh: NixOS habilita el login shell y HM genera `~/.zshrc`).

## SPEC-08. Secretos

- sops-nix con age (o KMS vía OIDC en CI) como único gestor.
- Claves privadas fuera del repo; modo de secreto por defecto `0400`.
- MAY ampliarse el modo solo con justificación en el ADR del feature.
- Cada host MUST tener regla de `creation_rules` propia o grupo justificado.
- Rotación documentada; un secreto revocado MUST re-cifrarse.
- PROHIBIDO: claves en git, secretos en texto plano, `mode = "0444"` sin ADR.

## SPEC-09. Wrappers

- Un wrapper MUST definir `package`.
- La configuración MUST vivir junto al wrapper (sidecars versionados).
- El wrapper MUST exponerse también como módulo NixOS/HM que instala `packages.<sys>.<n>`.
- Las dependencias en runtime MUST ser explícitas.
- Prohibido repetir la lista de dependencias por host: MUST usarse override por módulo.

## SPEC-10. Purity y reproducibilidad

- `flake.lock` MUST estar commiteado.
- El hardware config MUST estar dentro de git (o cifrado con sops).
- PROHIBIDO `builtins.currentSystem`.
- El build MUST no requerir red salvo fetch de inputs fijados.
- Los hosts MUST fijar `nixpkgs.hostPlatform` explícitamente.

## SPEC-11. Testing y aceptación

| Nivel | Requisito | Comando |
|---|---|---|
| Eval | Todo output evalúa | `nix flake check --all-systems --keep-going` |
| Build | Todo host construye | `nix build .#nixosConfigurations.<h>.config.system.build.toplevel` |
| Boot | VM arranca y hace login | `checks.<sys>.vm-<h>` (runNixOSTest) |
| Wrapper | Binario envuelto ejecuta | `checks.<sys>.wrapper-<n>` |
| Secretos | Descifra y modo correcto | test de secrets |
| Formato | Sin diffs | `nix fmt -- --check` |

## SPEC-12. Seguridad

- Firewall activo por defecto; desactivarlo MUST justificarse por host.
- `services.openssh.settings.PermitRootLogin = "no"`; autenticación por clave.
- `users.mutableUsers = false` con `hashedPasswordFile`.
- Sin contraseñas en texto plano en el repo.
- Los servicios expuestos MUST pasar por reverse proxy con TLS.

## SPEC-13. Fuera de alcance

- Contribuir a nixpkgs (nixpkgs-review).
- Soporte multi-tenant.
- Migración completa de dotfiles no gestionables.

## SPEC-14. Verificación de conformidad

Checklist por host en el [plan de implementación](../04-planning/implementation-plan.md).
La CI MUST ejecutar `check-docs.sh` y `nix flake check`.
