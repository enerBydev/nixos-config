---
status: draft
version: 0.1.0
updated: 2026-12-22
owner: enerby
---

# Runbook: malla zero-trust (Headscale + Tailscale)

> **Estado:** [Previsto, no probado] en ejecución. La configuración compila y
> el sistema de la VM construye (`nix flake check --all-systems --no-build` y
> `nix build` del VM), pero Headscale y el cliente Tailscale **no se han
> arrancado ni probado todavía**: `tailscale up`, MagicDNS y DERP no están
> ejercitados. Este documento describe el procedimiento posterior al
> despliegue, no un resultado ya verificado.

## Alcance

Servidor Headscale y cliente Tailscale en el **mismo host** (`enerbyvm`, QA),
que actúa como primer nodo de prueba de la malla. No hay nodos externos ni
servidor de producción todavía. Headscale es el plano de control
(equivalente a `controlplane.tailscale.com`); el cliente habla con él por
`http://127.0.0.1:8081`.

## Componentes y puertos

Todo escucha en `127.0.0.1`; ningún módulo abre puertos en el firewall.

| Servicio | Dirección | Función | Estado |
|---|---|---|---|
| Headscale | `127.0.0.1:8081` | API de control, registro de nodos | `/var/lib/headscale` |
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
`services.tailscale` con `my.headscale.enable` (default `false`). Valores
verificados con `nix eval` contra `nixos-26.11` y el
`config-example.yaml` de Headscale 0.29.8:

| Opción | Valor |
|---|---|
| `listen_addr` | `127.0.0.1:8081` |
| `server_url` | `http://127.0.0.1:8081` |
| `prefixes.v4` / `v6` | `100.64.0.0/10` / `fd7a:115c:a1e0::/48` |
| `dns.magic_dns` | `true` |
| `dns.base_domain` | `enerbyvm.mesh` |
| `dns.override_local_dns` | `false` (no reescribe el DNS del host) |
| `policy.mode` | `file` sin ruta = allow-all (sin ACL todavía) |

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
   curl -sf http://127.0.0.1:8081/health
   ss -ltn | grep -E ':(8081|9091|50443) '
   ```

   Los tres puertos deben aparecer solo en `127.0.0.1`.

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
   sudo tailscale up --login-server http://127.0.0.1:8081 --auth-key <KEY>
   ```

   Sin preauth key: `sudo tailscale up --login-server http://127.0.0.1:8081`
   imprime un identificador de autenticación y se aprueba con
   `sudo headscale auth register --auth-id <ID> --user enerby`
   (`headscale nodes register` está deprecado en 0.29).
   Añadir `--accept-dns` solo si se quiere probar MagicDNS en este host.

6. **Verificar la malla:**

   ```bash
   tailscale status
   tailscale ip -4                 # debe caer en 100.64.0.0/10
   sudo headscale nodes list
   ```

## Pendiente / no probado

- Arranque real de `headscale.service` y `tailscaled.service` en la VM
  (el smoke test no los comprueba).
- `tailscale up` contra este servidor, registro del nodo y `tailscale ping`.
- MagicDNS: resolución `<host>.enerbyvm.mesh` con `--accept-dns`
  (aquí `override_local_dns = false`).
- DERP público (necesita internet) y cualquier nodo fuera del host.
- ACL/policy: ahora es allow-all; no hay política zero-trust real escrita.
- TLS: sin certificado, todo es HTTP en loopback.

## Riesgos

- Una actualización de Headscale puede migrar el SQLite sin vuelta atrás:
  backup de `/var/lib/headscale` antes de desplegar.
- Sin DERP propio ni TLS, la conexión depende de internet para el relay
  público; en local solo funcionan las conexiones directas.
- La clave de preauth es un secreto efímero: no dejarla en el historial.
