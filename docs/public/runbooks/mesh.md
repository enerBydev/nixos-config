---
status: draft
version: 0.2.0
updated: 2026-12-22
owner: enerby
---

# Runbook: malla zero-trust (Headscale + Tailscale)

> **Estado:** [Previsto, no probado] en ejecución. La configuración compila y
> el sistema de la VM construye (`nix flake check --all-systems --no-build` y
> `nix build` del VM), pero Headscale y el cliente Tailscale **no se han
> arrancado ni probado todavía**: `tailscale up`, MagicDNS, DERP y la unión de
> un segundo nodo por LAN no están ejercitados. Este documento describe el
> procedimiento posterior al despliegue, no un resultado ya verificado.

## Alcance

Servidor Headscale y cliente Tailscale en el **mismo host** (`enerbyvm`, QA),
que actúa como primer nodo y plano de control. Desde #29b Headscale escucha
también en la LAN de la VM (`192.168.122.211:8081`) para que otros nodos del
segmento `192.168.122.0/24` puedan unirse. Sigue siendo QA: HTTP sin TLS y sin
servidor de producción.

## Componentes y puertos

Solo el puerto de control TCP 8081 se abre en el firewall de `enerbyvm`;
métricas, gRPC y el socket de la CLI siguen en loopback.

| Servicio | Dirección | Función | Estado |
|---|---|---|---|
| Headscale | `0.0.0.0:8081` (TCP 8081 abierto) | API de control, registro de nodos | `/var/lib/headscale` |
| Headscale métricas | `127.0.0.1:9091` | `/metrics` y `/debug` | — |
| Headscale gRPC | `127.0.0.1:50443` | API remota de la CLI | — |
| Headscale CLI | `/run/headscale/headscale.sock` | Socket local (grupo `headscale`) | — |
| tailscaled | `41641/udp` (default) | Cliente; el firewall no lo abre | `/var/lib/tailscale` |

**Por qué 8081 y 9091:** el puerto 8080 es de Attic
(`modules/features/atticd`) y el 9090 de Prometheus
(`modules/features/monitoring`). Headscale usa por defecto esos dos mismos
puertos, así que el módulo fija `port = 8081` y
`metrics_listen_addr = "127.0.0.1:9091"`. `grpc_listen_addr` se fija a
`127.0.0.1:50443` porque el default de la CLI es `:50443` (todas las
interfaces).

Estado persistente: `/var/lib/headscale` (SQLite `db.sqlite`, clave Noise y
clave DERP) y `/var/lib/tailscale`. Ambos están en la lista de
`environment.persistence."/persist"` de `enerbyvm`; sin eso se perderían
nodos y claves en cada arranque.

## Configuración (verificada)

`modules/features/headscale/default.nix` activa `services.headscale` y
`services.tailscale` con `my.headscale.enable` (default `false`). El módulo
expone `my.headscale.address` y `my.headscale.serverUrl`, con default
loopback; `enerbyvm` (QA) los abre a la LAN:

| Opción | Default del módulo | `enerbyvm` (QA) |
|---|---|---|
| `listen_addr` (`address:8081`) | `127.0.0.1:8081` | `0.0.0.0:8081` |
| `server_url` | `http://127.0.0.1:8081` | `http://192.168.122.211:8081` |
| `networking.firewall.allowedTCPPorts` | — | `[ 22 8081 ]` (8081 explícito) |
| `prefixes.v4` / `v6` | `100.64.0.0/10` / `fd7a:115c:a1e0::/48` | igual |
| `dns.magic_dns` | `true` | igual |
| `dns.base_domain` | `enerbyvm.mesh` | igual |
| `dns.override_local_dns` | `false` (no reescribe el DNS del host) | igual |
| `policy.mode` | `file` sin ruta = allow-all (sin ACL todavía) | igual |

`ip_prefixes` **ya no existe** en Headscale 0.29: el nombre real es
`prefixes.v4`/`prefixes.v6`. El **DERP embebido no aplica**: Headscale exige
`server_url` con `https` para servirlo y aquí es `http`. Se conserva el mapa
DERP público por defecto, que requiere internet.

## Procedimiento posterior al despliegue

1. **Desplegar** (ver [deploy](deploy.md)); aún no se ha hecho en la VM:

   ```bash
   sudo nixos-rebuild switch --flake .#enerbyvm
   ```

2. **Comprobar el servidor:**

   ```bash
   systemctl status headscale
   sudo headscale health
   curl -sf http://192.168.122.211:8081/health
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
   sudo tailscale up --login-server http://192.168.122.211:8081 --auth-key <KEY>
   ```

   Sin preauth key: `sudo tailscale up --login-server http://192.168.122.211:8081`
   imprime un identificador de autenticación y se aprueba con
   `sudo headscale auth register --auth-id <ID> --user enerby`
   (`headscale nodes register` está deprecado en 0.29).
   Añadir `--accept-dns` solo si se quiere probar MagicDNS en este host.
   Si el nodo ya estaba unido contra `127.0.0.1`, hay que relogarlo
   (`sudo tailscale logout` y repetir `tailscale up` con la URL de LAN).

6. **Verificar la malla:**

   ```bash
   tailscale status
   tailscale ip -4                 # debe caer en 100.64.0.0/10
   sudo headscale nodes list
   ```

## Unir un segundo nodo por LAN

Requisitos: el segundo nodo está en `192.168.122.0/24`, tiene Tailscale
instalado y no usa una cuenta de Tailscale Cloud.

1. **Comprobar alcance** desde el segundo nodo:

   ```bash
   curl -sf http://192.168.122.211:8081/health && echo ok
   ```

   Si falla, revisar que `enerbyvm` esté encendida y que el firewall tenga el
   TCP 8081:
   `nix eval --json .#nixosConfigurations.enerbyvm.config.networking.firewall.allowedTCPPorts`.

2. **Crear la preauth key** en `enerbyvm` (mismo procedimiento del paso 4;
   una clave `--reusable` sirve para varios nodos durante su vigencia):

   ```bash
   sudo headscale preauthkeys create --user <ID> --reusable --expiration 1h
   ```

3. **Unir el nodo** (en el segundo nodo):

   ```bash
   sudo tailscale up --login-server http://192.168.122.211:8081 --auth-key <KEY>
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

> **Advertencia (QA):** este servidor es **HTTP sin TLS**. La preauth key, el
> tráfico de control y los metadatos de la malla viajan en claro por la LAN.
> Usarlo solo en el segmento de confianza `192.168.122.0/24`, con claves
> efímeras y nunca con datos reales. Antes de salir de la LAN hace falta TLS
> (reverse proxy + certificado) o exponer Headscale por HTTPS.

## Pendiente / no probado

- Arranque real de `headscale.service` y `tailscaled.service` en la VM
  (el smoke test no los comprueba).
- `tailscale up` contra este servidor, registro del nodo y `tailscale ping`.
- Unión de un **segundo nodo por LAN** y resolución entre nodos.
- MagicDNS: resolución `<host>.enerbyvm.mesh` con `--accept-dns`
  (aquí `override_local_dns = false`).
- DERP público (necesita internet) y cualquier nodo fuera de la LAN.
- ACL/policy: ahora es allow-all; no hay política zero-trust real escrita.
- TLS: sin certificado; el control es HTTP en loopback y en la LAN.

## Riesgos

- Una actualización de Headscale puede migrar el SQLite sin vuelta atrás:
  backup de `/var/lib/headscale` antes de desplegar.
- Sin DERP propio ni TLS, la conexión depende de internet para el relay
  público; en local solo funcionan las conexiones directas.
- El puerto 8081 queda expuesto a toda la LAN: el registro exige preauth key
  o aprobación, pero sin TLS una clave puede interceptarse. No abrirlo fuera
  del segmento de QA.
- La clave de preauth es un secreto efímero: no dejarla en el historial.