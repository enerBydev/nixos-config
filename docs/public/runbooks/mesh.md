---
status: draft
version: 0.5.3
updated: 2026-12-22
owner: enerby
---

# Runbook: malla zero-trust (Headscale + Tailscale)

> **Estado:** [Previsto, no probado] en ejecución. La configuración compila y
> el sistema de la VM construye (`nix flake check --all-systems --no-build` y
> `nix build` del VM), pero Headscale y el cliente Tailscale **no se han
> arrancado ni probado todavía**: `tailscale up`, MagicDNS, DERP y la unión de
> un segundo nodo por LAN no están ejercitados. El TLS autofirmado (#29c)
> tampoco: solo se ha verificado por evaluación y construcción. Este documento
> describe el procedimiento posterior al despliegue, no un resultado ya
> verificado.

## Alcance

Servidor Headscale y cliente Tailscale en el **mismo host** (`enerbyvm`, QA),
que actúa como primer nodo y plano de control. Desde #29b Headscale escucha
también en la LAN de la VM (`192.168.122.211:8081`) para que otros nodos del
segmento `192.168.122.0/24` puedan unirse. Desde #29c sirve **HTTPS con una CA
autofirmada local**: ACME necesita el token de Cloudflare y está bloqueado. La
CA es local de QA, **no una CA pública**, y sigue sin ser un servidor de
producción.

## Componentes y puertos

Solo el puerto de control TCP 8081 se abre en el firewall de `enerbyvm`;
métricas, gRPC y el socket de la CLI siguen en loopback.

| Servicio | Dirección | Función | Estado |
|---|---|---|---|
| Headscale | `0.0.0.0:8081` (TCP 8081 abierto, HTTPS) | API de control, registro de nodos | `/var/lib/headscale` |
| headscale-tls | oneshot, antes de Headscale | Genera la CA local y el cert de servidor | `/var/lib/headscale/tls` |
| Headscale métricas | `127.0.0.1:9091` | `/metrics` y `/debug` | — |
| Headscale gRPC | `127.0.0.1:50443` | API remota de la CLI | — |
| Headscale CLI | `/run/headscale/headscale.sock` | Socket local (grupo `headscale`) | — |
| tailscaled | `41641/udp` (default) | Cliente; el firewall no lo abre. Con TLS confía en la CA local vía `SSL_CERT_FILE` | `/var/lib/tailscale` |

**Por qué 8081 y 9091:** el puerto 8080 es de Attic
(`modules/features/atticd`) y el 9090 de Prometheus
(`modules/features/monitoring`). Headscale usa por defecto esos dos mismos
puertos, así que el módulo fija `port = 8081` y
`metrics_listen_addr = "127.0.0.1:9091"`. `grpc_listen_addr` se fija a
`127.0.0.1:50443` porque el default de la CLI es `:50443` (todas las
interfaces).

Estado persistente: `/var/lib/headscale` (SQLite `db.sqlite`, clave Noise,
clave DERP y, desde #29c, `tls/`) y `/var/lib/tailscale`. Ambos están en la
lista de `environment.persistence."/persist"` de `enerbyvm`; sin eso se
perderían nodos, claves y la CA en cada arranque.

## Configuración (verificada por evaluación)

`modules/features/headscale/default.nix` activa `services.headscale` y
`services.tailscale` con `my.headscale.enable` (default `false`). El módulo
expone `my.headscale.address`, `my.headscale.serverUrl`,
`my.headscale.tls.enable` (default `false`),
`my.headscale.tlsDir` (default `/var/lib/headscale/tls`) y
`my.headscale.policyFile` (default `null` = allow-all, ver
[Política ACL](#política-acl-29e)). `enerbyvm` (QA) los abre a la LAN,
activa TLS y carga la política de ejemplo:

| Opción | Default del módulo | `enerbyvm` (QA) |
|---|---|---|
| `listen_addr` (`address:8081`) | `127.0.0.1:8081` | `0.0.0.0:8081` |
| `server_url` | `http://127.0.0.1:8081` | `https://192.168.122.211:8081` |
| `my.headscale.tls.enable` | `false` | `true` |
| `my.headscale.tlsDir` | `/var/lib/headscale/tls` | igual |
| `settings.tls_cert_path` / `tls_key_path` | — (null) | `<tlsDir>/server.crt` / `server.key` |
| `systemd.services.tailscaled.environment.SSL_CERT_FILE` | — (sin TLS) | `<tlsDir>/ca.crt` |
| `networking.firewall.allowedTCPPorts` | — | `[ 22 8081 ]` (8081 explícito) |
| `prefixes.v4` / `v6` | `100.64.0.0/10` / `fd7a:115c:a1e0::/48` | igual |
| `dns.magic_dns` | `true` | igual |
| `dns.base_domain` | `enerbyvm.mesh` | igual |
| `dns.override_local_dns` | `false` (no reescribe el DNS del host) | igual |
| `my.headscale.policyFile` | `null` = allow-all | `modules/features/headscale/policy.hujson` |
| `policy.mode` / `policy.path` | `file` sin ruta = allow-all | `file` + `policy.hujson` |

`ip_prefixes` **ya no existe** en Headscale 0.29: el nombre real es
`prefixes.v4`/`prefixes.v6`.

**TLS autofirmado (#29c).** `headscale-tls.service` es un oneshot con
`RemainAfterExit` que Headscale requiere y tras el que arranca. Si no existen,
genera con openssl una CA propia (`ca.crt`/`ca.key`) y un certificado de
servidor firmado por ella (`server.crt`/`server.key`), idempotente (si ya
existen no los toca) y **sin red**: no depende de ACME ni de internet, así que
puede generarlos en la activación. SAN: `IP:192.168.122.211`, `IP:127.0.0.1`,
`DNS:enerbyvm.mesh`, `DNS:localhost`. Las claves quedan en disco con modo
0600 (la del servidor es del usuario `headscale`; la de la CA, solo root),
nunca en el store de Nix. El `tailscaled` del propio host recibe
`SSL_CERT_FILE=<tlsDir>/ca.crt` y arranca después de `headscale-tls.service`
(`wants`/`after`), así que confía en la CA sin pasar el entorno a cada
comando.

**DERP.** El DERP embebido no está habilitado: con `server_url` http Headscale
no lo sirve (config-example.yaml, 0.29.8). Con el TLS autofirmado de #29c ya
sería posible, pero queda pendiente. Se conserva el mapa DERP público por
defecto (requiere internet).

## Política ACL (#29e)

`my.headscale.policyFile` (default `null`) carga una política HuJSON. Con
`null` no se configura `policy.path`: Headscale permite todo el tráfico
entre nodos (allow-all). Si se define, el módulo fija
`policy.mode = "file"` y `policy.path` a esa ruta. `enerbyvm` usa
`modules/features/headscale/policy.hujson`.

La política de ejemplo:

- `tagOwners`: `tag:server` y `tag:client` pertenecen a `enerby@`.
- ACLs: `tag:client` -> `tag:server` solo a los puertos 22, 3000, 8080,
  8081, 9090 y 9093; `tag:client` -> `tag:client` en cualquier puerto.
- `ssh`: `tag:client` -> `tag:server` acepta Tailscale SSH para los
  usuarios `root` y `enerby`. Solo se aplica si `tailscaled` corre con
  `--ssh` (ver [Tailscale SSH](#tailscale-ssh-opcional-no-activo)); el
  puerto 22 de `acls` sigue siendo el SSH normal y la LAN no pasa por
  Tailscale SSH.
- `tests`: `tag:client` -> `tag:server` acepta 22 y 3000 y deniega 9999;
  `tag:client` -> `tag:client` acepta 41641 (cualquier puerto). Resuelven
  contra nodos vivos: necesitan al menos un nodo con cada tag.
- **Default deny**: al haber reglas en `acls`, lo que no casan se deniega;
  no hay regla comodín.

Validación con el binario real (Headscale 0.29.8 en marcha; `policy check`
habla por gRPC con el servidor y ejecuta el bloque `tests` contra sus nodos):

```bash
sudo headscale policy check -f modules/features/headscale/policy.hujson
# Policy is valid
```

Sin servidor en marcha existe
`--bypass-grpc-and-access-database-directly` (necesita la base de datos).
La política se validó contra una instancia temporal 0.29.8 con el usuario
`enerby` y dos nodos de prueba etiquetados `tag:server` y `tag:client`, no
contra la VM. Un caso negativo (pedir `deny` de 22, que está aceptado)
devuelve `test(s) failed: ... expected DENIED, got ALLOWED`: los tests se
evalúan de verdad, no solo se parsean.

Asignar tags (sin tags, las reglas por tag no casan):

```bash
sudo headscale nodes list
sudo headscale nodes tag -i <ID> -t tag:server   # enerbyvm
sudo headscale nodes tag -i <ID> -t tag:client   # otros nodos
```

Un nodo **sin tag** conserva su identidad de usuario: la política no le
afecta al plano de control (la conexión al servidor de control no pasa por el
packet filter), pero **todo su tráfico de malla queda denegado** por el
default deny, porque no casa ninguna regla (no hay reglas por usuario ni
`autogroup:self`). Etiquetar los nodos antes de recargar, o añadir una regla
para su usuario si debe seguir teniendo acceso.

### Recarga y semántica de tests

**Reiniciar, no SIGHUP.** `policy.path` apunta a un fichero del store de Nix:
tras un redeploy la ruta cambia (nuevo hash) y `systemctl reload` (SIGHUP)
relee la ruta configurada al arrancar, es decir, la política anterior. Usar:

```bash
sudo systemctl restart headscale
```

`tests` se ejecuta en dos momentos distintos:

- **Al arrancar**: se ejecuta, pero un fallo solo avisa
  (`policy tests failed at boot; server starting anyway`) y el servidor
  arranca con la política. Una política sintácticamente inválida sí impide
  el arranque.
- **En cada escritura** (`headscale policy check`, `headscale policy set` y
  recarga por SIGHUP): un test fallido rechaza el cambio y se conserva la
  política anterior. Como `tag:client`/`tag:server` se resuelven contra
  nodos vivos, hay que etiquetar los nodos antes de recargar o la recarga
  falla.

### Tailscale SSH (opcional, no activo)

La política ya tiene el bloque `ssh`, pero Tailscale SSH **no está
habilitado en el host en este ciclo**: `tailscaled` solo lo activa con
`--ssh`. El puerto 22 de la ACL sigue siendo SSH normal, y la LAN no se ve
afectada: Tailscale SSH intercepta el 22 **solo** en la interfaz tailnet.

Para habilitarlo, añadir el flag al cliente del host:

```nix
services.tailscale.extraUpFlags = [ "--ssh" ];
```

(o, en caliente, `sudo tailscale set --ssh`). Requiere el bloque `ssh` de
la política: sin él Tailscale SSH deniega todo aunque `acls` acepte el
puerto 22.

> **Advertencia de lockout:** con `--ssh`, si la política no acepta tu
> usuario u origen, o `tailscaled` no arranca, pierdes el SSH por la malla.
> El SSH por LAN (`192.168.122.211:22`) no se ve afectado, así que solo es
> un lockout total si dependes exclusivamente de la malla.

Revertirlo desde la consola de la VM (virt-manager/qemu), sin depender del SSH:

1. Quitar `--ssh` de la configuración y reconstruir, o volver a la
   generación anterior:

   ```bash
   sudo nixos-rebuild switch --flake .#enerbyvm   # ya sin --ssh
   sudo nixos-rebuild switch --rollback           # o la generación previa
   ```

2. Parche inmediato sin reconstruir: `sudo systemctl stop tailscaled`
   deja de interceptar el 22 en la malla (el SSH de LAN sigue).

No probado en la VM: solo la validación de la política con Headscale 0.29.8.

### Alta de un nodo permanente con tags

Un nodo etiquetado y sin caducidad se da de alta en cuatro pasos.

**Verificado con la CLI de Headscale 0.29.8:** `preauthkeys create --tags`,
`nodes expire --disable`, `nodes expire` y `nodes delete`. **No probado:** el
alta completa de un nodo nuevo con una key etiquetada (unión, aplicación real
de tags y ACL, `tailscale ping`).

1. **Crear la preauth key con tags** (el flag `--user` pide el ID numérico,
   no el nombre):

   ```bash
   sudo headscale preauthkeys create --user <ID> --tags tag:client --expiration 24h
   ```

   Añadir `--reusable` si la clave debe servir para varios nodos mientras esté
   vigente. La expiración de la key solo limita **hasta cuándo se puede
   registrar** un nodo, no cuánto vive el nodo: una vez registrado no hereda
   esa fecha. Aun así, el nodo puede tener su propia caducidad, por eso el
   paso 3.

2. **Registrar el nodo** en el cliente, confiando en la CA local como en la
   sección anterior:

   ```bash
   sudo env SSL_CERT_FILE=/ruta/headscale-qa-ca.crt \
     tailscale up --login-server https://192.168.122.211:8081 --auth-key <KEY>
   ```

   Tras registrarse, el nodo debe aparecer con los tags de la key.

3. **Desactivar la caducidad** (nodo permanente), desde `enerbyvm`:

   ```bash
   sudo headscale nodes expire -i <ID> --disable
   ```

4. **Verificar** con `nodes list`:

   ```bash
   sudo headscale nodes list
   ```

   El nodo debe mostrar `Expiration` **N/A** y el tag esperado (p. ej.
   `tag:client`). Si muestra una fecha, repetir el paso 3.

### Expiración y revocación del nodo

`nodes expire -i <ID> --disable` desactiva la expiración; los comandos
siguientes hacen lo contrario y revocan el nodo:

```bash
sudo headscale nodes list                 # anota el ID
sudo headscale nodes expire -i <ID>        # lo expira: fuerza reautenticación
sudo headscale nodes delete -i <ID>        # lo borra (pide confirmación)
```

Tras expirar o borrar, el cliente debe volver a unirse con una preauth key
nueva. No usar `nodes expire` sin `--disable` si se quiere conservar el nodo
permanente.

## Confiar en la CA local (clientes)

Headscale presenta un certificado firmado por la CA que se crea en la VM. Su
parte pública está en `/var/lib/headscale/tls/ca.crt` (0644; la clave privada
`ca.key` es 0600 de root). Ningún cliente confía en ella por defecto y hay que
distribuirla a mano. En `enerbyvm` el propio `tailscaled` ya la recibe por
`SSL_CERT_FILE` (#29d); los pasos siguientes son para el resto de clientes.
**Es una CA local de QA: no instalarla en sistemas de producción ni usarla con
datos reales.**

1. **Copiar la CA** desde `enerbyvm` al cliente (solo el certificado):

   ```bash
   # en enerbyvm
   sudo cat /var/lib/headscale/tls/ca.crt
   # guardar la salida como headscale-qa-ca.crt en el cliente
   ```

2. **Cliente userspace** (Tailscale y curl son Go/OpenSSL y respetan
   `SSL_CERT_FILE`):

   ```bash
   curl --cacert headscale-qa-ca.crt https://192.168.122.211:8081/health
   sudo env SSL_CERT_FILE=/ruta/headscale-qa-ca.crt \
     tailscale up --login-server https://192.168.122.211:8081
   ```

3. **NixOS** con `security.pki.certificateFiles`: copiar el PEM a una ruta
   del cliente fuera del store (p. ej. `/etc/headscale-qa-ca.crt`) y añadirla:

   ```nix
   security.pki.certificateFiles = [ /etc/headscale-qa-ca.crt ];
   ```

   El bundle de CA se genera en **tiempo de construcción**: el fichero debe
   existir en la máquina que construye (Nix lo copia al store), no solo en el
   cliente en runtime. Si no se quiere reconstruir, usar `SSL_CERT_FILE`.

4. **Verificar** la cadena y el nombre:

   ```bash
   openssl s_client -connect 192.168.122.211:8081 \
     -CAfile headscale-qa-ca.crt </dev/null 2>/dev/null | grep -E 'Verify return code|subject='
   # esperado: subject=CN = enerbyvm.mesh y Verify return code: 0 (ok)
   ```

## Procedimiento posterior al despliegue

1. **Desplegar** (ver [deploy](deploy.md)); aún no se ha hecho en la VM:

   ```bash
   sudo nixos-rebuild switch --flake .#enerbyvm
   ```

2. **Comprobar el servidor:**

   ```bash
   systemctl status headscale headscale-tls
   sudo headscale health
   curl -sf --cacert /var/lib/headscale/tls/ca.crt https://192.168.122.211:8081/health
   ss -ltn | grep -E ':(8081|9091|50443) '
   ```

   El 8081 debe escuchar en `0.0.0.0`; el 9091 y el 50443, solo en
   `127.0.0.1`.

3. **Crear el usuario** (la CLI usa el socket local, por eso `sudo`):

   ```bash
   sudo headscale users create enerby
   sudo headscale users list        # anota el ID numérico
   ```

4. **Crear una preauth key** (el flag `--user` pide el ID, no el nombre):

   ```bash
   sudo headscale preauthkeys create --user <ID> --reusable --expiration 24h
   ```

5. **Conectar el cliente** con la clave del paso anterior:

   ```bash
   sudo tailscale up --login-server https://192.168.122.211:8081 --auth-key <KEY>
   ```

   Sin preauth key: `tailscale up --login-server https://192.168.122.211:8081`
   imprime un identificador de autenticación y se aprueba con
   `sudo headscale auth register --auth-id <ID> --user enerby`
   (`headscale nodes register` está deprecado en 0.29).
   Añadir `--accept-dns` solo si se quiere probar MagicDNS en este host.
   Si el nodo ya estaba unido contra `http://` o `127.0.0.1`, hay que relogarlo
   (`sudo tailscale logout` y repetir `tailscale up` con la URL https).

6. **Verificar la malla:**

   ```bash
   tailscale status
   tailscale ip -4                 # debe caer en 100.64.0.0/10
   sudo headscale nodes list
   ```

## Unir un segundo nodo por LAN

Requisitos: el segundo nodo está en `192.168.122.0/24`, tiene Tailscale
instalado, no usa una cuenta de Tailscale Cloud y **confía en la CA local**
(sección anterior).

1. **Comprobar alcance** desde el segundo nodo:

   ```bash
   curl -sf --cacert headscale-qa-ca.crt https://192.168.122.211:8081/health && echo ok
   ```

   Si falla por certificado, falta la CA; si falla la conexión, revisar que
   `enerbyvm` esté encendida y que el firewall tenga el TCP 8081:
   `nix eval --json .#nixosConfigurations.enerbyvm.config.networking.firewall.allowedTCPPorts`.

2. **Crear la preauth key** en `enerbyvm` (mismo procedimiento del paso 4;
   una clave `--reusable` sirve para varios nodos durante su vigencia):

   ```bash
   sudo headscale preauthkeys create --user <ID> --reusable --expiration 1h
   ```

3. **Unir el nodo** (en el segundo nodo):

   ```bash
   sudo env SSL_CERT_FILE=/ruta/headscale-qa-ca.crt \
     tailscale up --login-server https://192.168.122.211:8081 --auth-key <KEY>
   ```

   Sin clave, se aprueba desde `enerbyvm` con
   `sudo headscale auth register --auth-id <ID> --user enerby`.
   Añadir `--accept-dns` solo si se quiere probar MagicDNS
   (`<host>.enerbyvm.mesh`).

4. **Verificar:**

   ```bash
   # en el segundo nodo
   tailscale status
   tailscale ip -4
   # en enerbyvm
   sudo headscale nodes list
   tailscale ping <nodo>
   ```

   La conexión directa usa UDP 41641 saliente; no hace falta abrirlo en el
   firewall. Si la red lo bloquea, Tailscale cae al DERP público (internet).

> **Advertencia (QA):** la CA y el certificado son locales de la VM. Instalar
> `ca.crt` en un cliente hace que ese cliente confíe en `enerbyvm` para
> cualquier nombre que la CA firme: usarlo solo en el segmento de confianza
> `192.168.122.0/24`, con claves efímeras y nunca con datos reales. El TLS
> protege el tránsito, pero no convierte esto en un servicio de producción.

## Pendiente / no probado

- Arranque real de `headscale.service`, `headscale-tls.service` y
  `tailscaled.service` en la VM (el smoke test no los comprueba).
- TLS autofirmado (#29c/#29d): generación en la activación, confianza de la
  CA en `tailscaled` y en clientes remotos, y unión por `https://` (solo
  evaluación y build).
- ACME/Let's Encrypt: bloqueado por el token de Cloudflare.
- Renovación del certificado de servidor (825 días): hoy es manual.
- `tailscale up` contra este servidor, registro del nodo y `tailscale ping`.
- Unión de un **segundo nodo por LAN** y resolución entre nodos.
- MagicDNS: resolución `<host>.enerbyvm.mesh` con `--accept-dns`
  (aquí `override_local_dns = false`).
- DERP público (necesita internet) y cualquier nodo fuera de la LAN.
- Tailscale SSH: el bloque `ssh` de la política está validado, pero
  `tailscaled --ssh` no se ha activado ni probado en la VM.
- ACL/policy: política de mínimo privilegio escrita y validada con
  `headscale policy check` contra una instancia temporal con nodos
  etiquetados, pero no recargada en la VM ni con nodos reales etiquetados;
  sin tags el nodo actual queda con todo el tráfico de malla denegado.

## Riesgos

- Una actualización de Headscale puede migrar el SQLite sin vuelta atrás:
  backup de `/var/lib/headscale` antes de desplegar.
- CA local: quien confíe en ella acepta cualquier certificado que firme, y la
  clave privada vive en la VM (0600 root). No distribuirla fuera del QA.
- Si se pierde o no se persiste `/var/lib/headscale/tls`, se regenera la CA y
  los clientes que confiaban en la anterior dejan de conectar hasta
  redistribuirla.
- Sin DERP propio, la conexión depende de internet para el relay público; en
  local solo funcionan las conexiones directas.
- El puerto 8081 queda expuesto a toda la LAN: ahora es HTTPS, pero el
  registro sigue exigiendo preauth key o aprobación. No abrirlo fuera del
  segmento de QA.
- La clave de preauth es un secreto efímero: no dejarla en el historial.
- Activar la política sin etiquetar los nodos deja la malla sin tráfico
  (default deny; el plano de control sigue funcionando). Etiquetar antes de
  recargar.
- Con `tests` en la política, una recarga (SIGHUP) o `policy set` falla
  mientras falte algún nodo con `tag:server`/`tag:client`; al arrancar solo
  avisa. Etiquetar primero.
- El nodo es permanente (`Expiration` N/A): si se pierde la clave del
  cliente, no caduca solo; revocarlo con `nodes expire` o `nodes delete`.
