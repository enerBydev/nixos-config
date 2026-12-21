---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Primeros pasos

Synaptic Dendritic Nix está en **pre-alpha**. Hoy puedes evaluar el flake,
construir el host de pruebas `enerbyvm` y ejecutar sus checks. Los demás hosts
todavía no existen en el repositorio.

## Requisitos

- Linux. `x86_64-linux` es la plataforma obligatoria; `aarch64-linux` es opcional.
- Nix con `nix-command` y `flakes` habilitados.
- Git.
- Para el test de VM: virtualización (QEMU; KVM acelera) y bastante disco/tiempo.
- Para aplicar a una máquina: acceso de administrador al host NixOS de destino.

No hace falta clonar secretos ni claves para construir `enerbyvm`: el host de
pruebas no usa secretos.

## Obtener el código

```bash
git clone <url-del-repo> nixos-config
cd nixos-config
```

## Explorar el flake

```bash
nix flake show
```

Hoy aparecen `nixosConfigurations.enerbyvm`, los `nixosModules` (core, network,
user, boot, locale, nix, homeManager), `homeModules.enerby` y los `checks`.

## Evaluar sin construir

```bash
nix flake check --no-build
```

Comprueba que todo evalúa. Es rápido y no descarga el sistema completo.

## Construir el host de pruebas

```bash
nix build .#nixosConfigurations.enerbyvm.config.system.build.toplevel
```

Genera un enlace `result/` con el sistema completo. No cambia la máquina donde
lo ejecutas.

## Ejecutar los tests

```bash
nix build .#checks.x86_64-linux.host-enerbyvm  # build del toplevel
nix build .#checks.x86_64-linux.vm-enerbyvm    # arranque y login en VM
nix flake check                               # ambos
```

El test de VM arranca una NixOS en QEMU, espera a `multi-user.target`, comprueba
que el usuario existe y que zsh responde. Puede tardar y consumir recursos.

## Aplicar en un host

Desde la propia máquina NixOS de destino:

```bash
sudo nixos-rebuild switch --flake .#enerbyvm
```

Cambia el sistema y el arranque del host; úsalo solo en una máquina que
controlas. Para probar sin cambiar nada:

```bash
nixos-rebuild build --flake .#enerbyvm
```

## Verificar la documentación

```bash
bash docs/internal/tools/check-docs.sh
```

Valida front matter, enlaces relativos y referencias entre documentos.

## Siguientes pasos

- [Arquitectura](architecture.md)
- [Configuración](configuration.md)
- [Hosts](hosts.md)

## Problemas comunes

| Síntoma | Causa probable | Solución |
|---|---|---|
| `experimental Nix feature 'flakes' is disabled` | Flakes deshabilitados | Añadir `nix-command flakes` a `experimental-features`. |
| Build muy lento o descarga enorme | Sin caché binaria | Usar la caché disponible o dejar que el primer build complete. |
| El test de VM no arranca | Sin virtualización o poca memoria | Habilitar KVM, revisar RAM libre. |
| `check-docs.sh` falla | Front matter o enlace roto | Leer la ruta que reporta el error. |