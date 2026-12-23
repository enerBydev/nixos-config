---
status: draft
version: 0.1.0
updated: 2026-12-22
owner: enerby
---

# Runbook: remote builders y caché distribuida

> **Estado: [Previsto, no probado].** El módulo existe y evalúa, pero en esta
> sesión no hay un segundo host y el daemon local solo confía en `root`, así
> que **no se ha despachado ningún build**. `enerbyvm` mantiene
> `my.builders.enable = false` y la lista de máquinas vacía.

## Alcance

El módulo `modules/system/builders/default.nix` (`my.builders`) configura
builders remotos sobre las opciones de NixOS:

- `nix.distributedBuilds = true`;
- `nix.buildMachines` a partir de `my.builders.machines`;
- `nix.settings.builders-use-substitutes = true`.

El host que despacha sigue evaluando y firmando los derivations; el daemon
local copia los inputs al builder por SSH y recoge los outputs. La caché
binaria (Attic, ver [binary-cache.md](binary-cache.md)) no sustituye al
builder: evita reconstruir, el builder evita construir en el host.

## Arquitectura

```text
host que despacha (daemon local)
   |  evalúa .drv
   |  ssh (ssh-ng) ------> builder (daemon remoto)
   |  copia inputs           |  construye con sus maxJobs
   |  <----- outputs --------|
   |
   +-- substituter (Attic) <-- builder también puede descargar inputs
```

## Requisitos

| Requisito | Detalle |
|---|---|
| SSH no interactivo | El daemon local corre como `root`: la clave debe funcionar para `root@builder` sin passphrase ni agente. |
| Nix en el builder | Daemon de Nix funcionando y con espacio en su store. |
| Usuario trusted en el daemon remoto | El usuario SSH debe estar en `nix.settings.trusted-users` del builder; si no, el daemon remoto rechaza importar rutas y construir. |
| Misma instancia de nixpkgs | Builder y host deben evaluar con el mismo nixpkgs (ADR-0004). Con otra instancia cambian los hashes de los derivations y no hay caché compartida posible. |
| Mismo `system` | `x86_64-linux`, `aarch64-linux`… El builder solo acepta derivations de su sistema. |
| Caché visible (recomendado) | Con la misma URL y clave pública de Attic, `builders-use-substitutes` permite que el builder resuelva inputs. Si no la ve, Nix los copia por SSH. |
| Red y firewall | Puerto SSH alcanzable desde el host; `known_hosts` de root con la clave del builder. |

## Alta de un builder

1. Generar la clave en el host que despacha y guardarla **fuera del store**:

```bash
sudo install -d -m 0755 /var/lib/nix-builder
sudo ssh-keygen -t ed25519 -N '' -f /var/lib/nix-builder/id_ed25519
sudo chmod 0400 /var/lib/nix-builder/id_ed25519
```

2. Autorizar la clave pública en el builder (`authorized_keys` del usuario
   SSH) y confiar en el usuario en **su** daemon:

```nix
# En el builder, no en este repo:
nix.settings.trusted-users = [ "root" "@wheel" "builder" ];
```

3. Declarar la máquina en el host que despacha:

```nix
my.builders = {
  enable = true;
  machines = [
    {
      hostName = "builder";
      system = "x86_64-linux";
      sshUser = "builder";
      sshKey = "/var/lib/nix-builder/id_ed25519";
      maxJobs = 8;
      speedFactor = 2;
      protocol = "ssh-ng";
    }
  ];
};
```

4. Reconstruir el host y comprobar la configuración generada:

```bash
nix eval --json .#nixosConfigurations.enerbyvm.config.nix.buildMachines
sudo cat /etc/nix/machines
# ssh-ng://builder@builder x86_64-linux /var/lib/nix-builder/id_ed25519 8 2 - - -
```

En `enerbyvm` no hay ninguna máquina dada de alta: para probarlo haría falta
un segundo host.

## Verificar que un build se despacha

```bash
# 1. El daemon ve los builders configurados
nix config show | grep -E '^(builders|builders-use-substitutes)'

# 2. Conectividad y protocolo con el builder
nix store ping --store ssh-ng://builder

# 3. Forzar un build SOLO remoto (max-jobs 0) y ver el destino
nix build --max-jobs 0 \
  --builders 'ssh-ng://builder x86_64-linux - 8 2 - -' \
  -v --impure --expr 'derivation {
    name = "dispatch-test";
    system = builtins.currentSystem;
    builder = "/bin/sh";
    args = [ "-c" "echo dispatch-ok > $out" ];
  }' 2>&1 | grep -i "on 'ssh-ng://"

# 4. En el builder, mientras corre el build
journalctl -u nix-daemon -f
```

Sin `--builders` (ya en `/etc/nix/machines` basta `-v`) el mensaje de Nix es
del tipo `building '/nix/store/….drv' on 'ssh-ng://builder'…`. Si no aparece y
el build termina, se construyó en local: revisa `nix config show`, la clave y
el trusted-user del builder.

`--builders` es una opción restringida: solo un usuario trusted del daemon
local puede pasarla. Por eso el punto 3 exige `root` o un usuario en
`trusted-users` del host que despacha.

## Estado actual y limitaciones

- No verificado en esta sesión: no hay un segundo host con Nix y daemon
  accesible.
- El daemon local expone `trusted-users = root`; el usuario que ejecuta esta
  sesión no es trusted, así que `nix build --builders` fallaría por permisos
  aunque existiera el builder.
- `enerbyvm` evalúa con `my.builders.enable = false`, `nix.buildMachines = []`
  y `nix.distributedBuilds = false`. El módulo está importado para que las
  opciones existan, no para despachar.
- La ruta de dispatch real, la copia de inputs y la recogida de outputs no se
  han ejercitado: quedan [Previsto, no probado] hasta tener dos hosts.

## Referencias

- [ADR-0004: dos instancias de nixpkgs](../../internal/02-decisions/ADR-0004-dos-instancias-de-nixpkgs-sin-follows-entre-ellas.md)
- [Caché binaria Attic](binary-cache.md)
- Nix manual: `builders` y `builders-use-substitutes` en `nix.conf(5)`.