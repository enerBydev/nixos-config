---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbook: caché binaria Attic

> **Estado: [Previsto, no probado].** El servidor no está desplegado. El
> cliente existe en el repo como módulo `my.cache.attic`, deshabilitado en
> `enerbyvm`. Este runbook describe el despliegue futuro, no un
> procedimiento ejecutable hoy.

## Alcance

ADR-0007 decide Attic como caché binaria principal. El servidor (`atticd`)
vivirá en `enerbyservice`, un host que **todavía no existe** en este repo. El
módulo cliente ya está en `modules/system/cache/default.nix` y se activa con
`my.cache.attic.enable = true`.

## Arquitectura prevista

```text
host / CI  --push-->  atticd (enerbyservice)  --almacena-->  S3 compatible
host / CI  <--pull--  atticd                  <--lee------  S3 compatible
```

- Servidor: `atticd` en `enerbyservice`, con TLS y reverse proxy delante.
- Almacenamiento: S3 compatible (ADR-0007) más base de datos PostgreSQL en
  producción; SQLite solo para pruebas.
- Clientes: `attic` (paquete `attic-client`) y el post-build-hook del módulo
  `my.cache.attic`.
- URL de la caché: `https://<servidor>/<caché>`, por ejemplo
  `https://attic.example.org/enerby`. El último segmento es el nombre de la
  caché.

## 1. Desplegar el servidor [Previsto]

En `enerbyservice`, habilitar el módulo de NixOS de Attic:

```nix
services.atticd = {
  enable = true;
  environmentFile = "/run/secrets/atticd.env"; # fuera del store
  settings = {
    listen = "[::]:8080";
    api-endpoint = "https://attic.example.org/";
    allowed-hosts = [ "attic.example.org" ];
    database.url = "postgresql://atticd@localhost/atticd";
    storage = {
      type = "s3";
      region = "<región>";
      bucket = "<bucket>";
      endpoint = "https://<s3-endpoint>";
    };
    garbage-collection.interval = "12 hours";
  };
};
```

Después: configurar DNS y certificado para el nombre elegido, abrir solo
HTTPS en el proxy, y comprobar `systemctl status atticd` y
`curl https://<servidor>/nix-cache-info`.

## 2. Generar claves y tokens [Previsto]

Clave de firma de los tokens JWT (secreto del servidor, **nunca** al store):

```bash
openssl genrsa -traditional 4096 | base64 -w0
```

Guardar la salida en el fichero de entorno:

```text
ATTIC_SERVER_TOKEN_RS256_SECRET_BASE64="<salida del comando>"
```

Con el servidor arrancado, el primer arranque imprime un token raíz y el
comando `attic login`. El token raíz es todopoderoso: no se comparte ni se
guarda en el repo.

```bash
# Configura el servidor en ~/.config/attic/config.toml
attic login <servidor> https://attic.example.org/ "$ROOT_TOKEN"

# Crea la caché (el servidor genera su clave de firma)
attic cache create enerby --public

# Muestra la URL y la clave pública para trusted-public-keys
attic use enerby
```

La clave pública tiene la forma `<caché>:<base64>` y es la que se pone en
`my.cache.attic.publicKey`.

## 3. Token del cliente [Previsto]

Crear un token de mínimo privilegio por cliente:

```bash
# atticd-atticadm es el wrapper que expone services.atticd
# (usa el environmentFile y la config validada del servidor).
atticd-atticadm make-token \
  --sub "<host>" --validity "1y" \
  --pull "enerby" --push "enerby"
```

En el host que empuja, guardar el token en `/var/lib/attic/token`:

```bash
install -d -m 0755 /var/lib/attic
install -m 0400 /dev/stdin /var/lib/attic/token <<< "<token>"
```

El módulo `my.cache.attic` lee ese fichero **en runtime** desde el
post-build-hook; el token nunca entra en el store de Nix ni en la
configuración del repo.

```nix
my.cache.attic = {
  enable = true;
  url = "https://attic.example.org/enerby";
  publicKey = "enerby:<base64>";
  tokenFile = "/var/lib/attic/token";
};
```

## 4. Retención y GC [Previsto]

- Retención por caché: `attic cache configure enerby --retention-period '6 months'`.
- GC periódico: `[garbage-collection] interval` en `server.toml`.
- GC manual: `atticd --mode garbage-collector-once`.
- Consultar el estado: `attic cache info enerby`.

Respaldar **junto** la base de datos y el almacenamiento S3: una sin la otra
no permite restaurar la caché. El almacenamiento es reproducible desde los
builds, pero el backup evita reconstruir todo.

## 5. Verificación del cliente [Hoy, en eval]

```bash
# Defaults: enable=false, url y publicKey vacíos
nix eval --impure --json --expr \
  'let f = builtins.getFlake (toString ./.); in f.nixosConfigurations.enerbyvm.config.my.cache.attic'

nix flake check --all-systems --no-build
```

Con el servidor desplegado, la prueba real será
`nix build ... && attic push enerby ./result` seguido de
`nix-store --store https://attic.example.org/enerby -r ./result`.

## 6. Riesgos

- Una caché comprometida puede servir binarios maliciosos. Solo se confía en
  la clave propia (`trusted-public-keys`).
- El token de escritura es una credencial: permisos `0400`, rotación y
  revocación si se filtra.
- Sin servidor desplegado, habilitar `my.cache.attic.enable` deja un
  substituter inalcanzable; el hook hace push best-effort y no rompe builds.
- El GC de Attic no sustituye backups de la base de datos.

## Documentación relacionada

- [ADR-0007](../../internal/02-decisions/ADR-0007-attic-como-cache-binaria-principal.md).
- [Runbook de despliegue](deploy.md) y [rotación de secretos](secret-rotation.md).
