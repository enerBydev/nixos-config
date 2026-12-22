---
status: draft
version: 0.2.0
updated: 2026-12-22
owner: enerby
---

# Runbook: caché binaria Attic

> **Estado: servidor en QA sobre `enerbyvm`.** `atticd` corre en la VM con
> SQLite y almacenamiento local. El servidor de producción (S3 + PostgreSQL)
> vivirá en `enerbyservice`, que todavía no existe en este repo. La parte
> verificada hoy es la de la VM; lo marcado [Previsto] no se ha probado.

## Alcance

ADR-0007 decide Attic como caché binaria principal. Hay dos módulos:

- Servidor: `modules/features/atticd/default.nix` (`my.atticd`, default
  `false`). Despliega `services.atticd` (módulo de nixpkgs) e integra el
  cliente.
- Cliente: `modules/system/cache/default.nix` (`my.cache.attic`), con el
  substituter, la clave pública de confianza y el post-build-hook de push.

En `enerbyvm` (QA) `my.atticd.enable = true`. El cliente sigue deshabilitado
hasta rellenar `my.atticd.publicKey`.

## Arquitectura

```text
host / CI  --push-->  atticd  --almacena-->  storage
host / CI  <--pull--  atticd  <--lee------  storage
```

| Despliegue | Base de datos | Almacenamiento | Estado |
|---|---|---|---|
| enerbyvm (QA) | SQLite | local (`/var/lib/atticd/storage`) | Desplegado |
| enerbyservice (prod) | PostgreSQL | S3 compatible | [Previsto] |

PostgreSQL **no es obligatorio**: `atticd` soporta SQLite (valor por defecto
del módulo de nixpkgs) y PostgreSQL. La plantilla oficial recomienda
PostgreSQL para producción, pero la VM de QA usa SQLite. Tampoco hay servicio
de base de datos que desplegar en la VM por esta razón.

## 1. Servidor en la VM [Hoy]

```nix
my.atticd = {
  enable = true;
  cacheName = "enerby";   # nombre de la caché (URL del cliente)
  publicKey = "";         # se rellena tras crear la caché
  tokenFile = "/var/lib/attic/token";
};
```

Config efectiva (`nix eval`):

- `services.atticd`: escucha en `127.0.0.1:8080`, `api-endpoint =
  http://127.0.0.1:8080/`, `allowed-hosts = [127.0.0.1:8080 localhost:8080]`.
- `database.url = sqlite:///var/lib/atticd/server.db?mode=rwc`.
- `storage = { type = "local"; path = "/var/lib/atticd/storage"; }`.
- GC cada 12 horas.

El servicio corre con `DynamicUser` y `StateDirectory=atticd` (lo aporta el
módulo de nixpkgs): no hay usuario que crear a mano.

## 2. Secreto HS256 [Hoy]

Attic acepta RS256 (RSA) o HS256 (HMAC). Usamos HS256: un secreto simétrico
que firma y verifica los tokens. Se genera y se guarda cifrado con sops, nunca
en el store:

```bash
# 32 bytes aleatorios en base64
openssl rand -base64 32
```

El fichero sops `modules/system/secrets/atticd.yaml` tiene la clave
`atticd-env` y su valor es la línea de entorno completa:

```text
ATTIC_SERVER_TOKEN_HS256_SECRET_BASE64=<salida del comando>
```

sops-nix lo descifra en `/run/secrets/atticd-env`, que es el
`EnvironmentFile` de `atticd`. La regla de cifrado está en `.sops.yaml`.

## 3. Crear la caché y obtener la clave pública [Hoy]

El módulo de NixOS **no imprime un token raíz** en el primer arranque (eso
solo pasa con el modo out-of-box de `atticd` sin configuración). Los tokens se
firman con `atticd-atticadm`, que el módulo instala y que hereda el
`EnvironmentFile` del servidor.

```bash
# Token de administración (todopoderoso: no se comparte ni se versiona)
sudo atticd-atticadm make-token \
  --sub admin --validity 1y \
  --pull '*' --push '*' --delete '*' \
  --create-cache '*' --configure-cache '*' \
  --configure-cache-retention '*' --destroy-cache '*'

# Guardarlo solo en el llavero del operador y configurar el cliente
attic login local http://127.0.0.1:8080 '<token-admin>'
attic cache create enerby
attic cache configure enerby --public
attic cache info enerby   # imprime "Public Key: enerby:<base64>"
```

Con la clave pública, activar el cliente en `enerbyvm`:

```nix
my.atticd.publicKey = "enerby:<base64>";
```

A partir de ahí `my.cache.attic` queda habilitado con
`url = http://127.0.0.1:8080/enerby`, la `publicKey` y el `tokenFile`.

## 4. Token del cliente [Hoy]

El token de escritura no se puede generar de forma declarativa: es un JWT
firmado por el servidor y caduca. Se genera tras el despliegue:

```bash
sudo atticd-atticadm make-token \
  --sub enerbyvm --validity 1y --pull enerby --push enerby

# Guardarlo en el host que empuja (0400, root)
sudo install -d -m 0755 /var/lib/attic
sudo install -m 0400 /dev/stdin /var/lib/attic/token <<< '<token>'
```

El post-build-hook lee ese fichero en runtime; si no existe, no hace push y
el build local sigue funcionando.

## 5. Verificación [Hoy]

```bash
# Opciones del servidor y del cliente en enerbyvm
nix eval --json .#nixosConfigurations.enerbyvm.config.my.atticd
nix eval --json .#nixosConfigurations.enerbyvm.config.services.atticd.settings

# Evaluación de todo el flake (módulos, hosts y VM test)
nix flake check --all-systems --no-build

# Cierre completo de la VM
nix build .#nixosConfigurations.enerbyvm.config.system.build.vm
```

En la VM arrancada:

```bash
systemctl status atticd
curl -s http://127.0.0.1:8080/enerby/nix-cache-info
```

## 6. Retención y GC [Previsto]

- Retención por caché: `attic cache configure enerby --retention-period '6 months'`.
- GC automático: cada 12 horas (modo monolítico del servicio). El GC manual
  de una pasada queda pendiente de documentar con un comando probado: el
  binario `atticd` no está en PATH, solo el wrapper `atticd-atticadm`.
- Consultar estado: `attic cache info enerby`.

Respaldar **junto** la base de datos y el almacenamiento: una sin la otra no
permite restaurar la caché.

## 7. Riesgos

- Una caché comprometida puede servir binarios maliciosos. Solo se confía en
  la clave propia (`trusted-public-keys`).
- El token de escritura y el secreto HS256 son credenciales: permisos `0400`,
  rotación y revocación si se filtran. Rotar el secreto invalida todos los
  tokens.
- Sin servidor alcanzable, habilitar el cliente deja un substituter
  inalcanzable; el hook hace push best-effort y no rompe builds.
- El GC de Attic no sustituye backups.
- S3 y PostgreSQL en producción siguen pendientes de probar (enerbyservice).

## Documentación relacionada

- [ADR-0007](../../internal/02-decisions/ADR-0007-attic-como-cache-binaria-principal.md).
- [Runbook de despliegue](deploy.md) y [rotación de secretos](secret-rotation.md).
