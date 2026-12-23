---
status: draft
version: 0.4.3
updated: 2026-12-22
owner: enerby
---

# Runbook: observabilidad

> **Estado:** [Hoy] stack habilitado como QA en `enerbyvm`. El servidor real
> (`enerbyservice`) y los perfiles server son [previsto, no probado]. Diseño en
> ADR-0010: Prometheus + Grafana + Loki con Grafana Alloy; Vector y Matrix
> descartados.

## Alcance

Un solo stack de observabilidad para el host: métricas (Prometheus), logs
(Loki), visualización (Grafana), alertas (Alertmanager) y notificaciones (ntfy).
Alloy es la única ingesta. Todo es QA de la VM: no hay servidor real todavía.

## Componentes y puertos

Todo escucha en `127.0.0.1`; ningún módulo abre puertos en el firewall.

| Servicio | Puerto | Función | Datos |
|---|---|---|---|
| Grafana | 3000 | UI y dashboards | `/var/lib/grafana` (`data/grafana.db`) |
| Prometheus | 9090 | Métricas (retención 30d) | `/var/lib/prometheus2` |
| node exporter | 9100 | Métricas del host | — |
| blackbox exporter | 9115 | Sondas HTTP de los endpoints locales | — |
| Loki | 3100 HTTP / 9096 gRPC | Logs (retención 30d) | `/var/lib/loki` |
| Alloy | 12345 | Ingesta: journal → Loki, node exporter → Prometheus | `/var/lib/alloy` |
| Alertmanager | 9093 | Enrutado de alertas | `/var/lib/alertmanager` |
| alertmanager-ntfy | 8000 | Puente webhook → ntfy | — |
| ntfy | 2586 | Notificaciones push | `/var/lib/ntfy-sh` |

Alloy envía las métricas del node exporter a Prometheus con remote write
(`--web.enable-remote-write-receiver`), no con scrape directo.

## Sondas HTTP (blackbox)

`services.prometheus.exporters.blackbox` comprueba que los endpoints
responden. Prometheus scrapea `/probe` y el relabeling estándar pasa la URL
del target a `__param_target` (y la conserva como label `instance`); la
dirección scrapeada es `127.0.0.1:9115`. Hay dos jobs con módulos separados:

- `blackbox` (`http_2xx`, valida TLS): Grafana y Attic.
- `blackbox-insecure` (`http_2xx_insecure`, solo si
  `my.monitoring.blackbox.insecureSkipVerify` está activo): Headscale.

| Job | Endpoint sondeado | Servicio |
|---|---|---|
| `blackbox` | `http://127.0.0.1:3000/api/health` | Grafana |
| `blackbox` | `http://127.0.0.1:8080` | Attic |
| `blackbox-insecure` | `https://127.0.0.1:8081/health` | Headscale |

Grafana se sondea en `/api/health`, no en `/`: la raíz responde 302 hacia
`/login` y `http_2xx` sigue redirects, así que `/` podría devolver 200 sin
probar el endpoint de salud real.

**Límite de QA:** la sonda de Headscale usa
`tls_config.insecure_skip_verify = true` porque en `enerbyvm` sirve un
certificado de CA local autofirmada (#29c). Se activa solo con
`my.monitoring.blackbox.insecureSkipVerify` en el host de QA; el default es
`false` y en producción debe validarse el certificado. El skip está aislado
en `http_2xx_insecure` y el job `blackbox-insecure`: no afecta a
`http_2xx` ni a futuras sondas HTTPS. Sin la opción (producción) Headscale
no se sondea; cuando su TLS sea válido debe moverse al job `blackbox` con
`http_2xx`.

## Acceso por túnel SSH

Nunca se expone el stack a la red; se accede desde tu máquina:

```bash
ssh -N -L 3000:127.0.0.1:3000 \
       -L 9090:127.0.0.1:9090 \
       -L 9093:127.0.0.1:9093 \
       -L 3100:127.0.0.1:3100 \
       -L 2586:127.0.0.1:2586 \
       enerby@enerbyvm
```

Luego abre `http://127.0.0.1:3000` (Grafana), `http://127.0.0.1:9090`
(Prometheus), `http://127.0.0.1:9093` (Alertmanager) y
`http://127.0.0.1:3100/ready` (Loki).

## Credenciales de Grafana

El usuario es `admin` y la contraseña viene de sops
(`grafana-admin-password`), no de `admin/admin`. La `secret_key` de Grafana
también viene de sops (`grafana-secret-key`); ambas se leen en
`/run/secrets` con el file provider de Grafana (`$__file{...}`).

```bash
sudo cat /run/secrets/grafana-admin-password
```

En la VM de QA el secreto se descifra en el arranque con la age key del host
(`/var/lib/sops-nix/age.key`); sin esa key la VM no activa. No se usa
`admin/admin` en ningún entorno.

## Datasources y dashboards como código

Datasources provisionados por `services.grafana.provision.datasources`:

- Prometheus: `http://127.0.0.1:9090` (uid `prometheus`, por defecto).
- Loki: `http://127.0.0.1:3100` (uid `loki`).

Los dashboards están versionados en
`modules/features/monitoring/dashboards/` y el provider apunta a ese
directorio con `allowUiUpdates = false` y `disableDeletion = true`:

- `node-overview.json`: CPU y memoria disponible del host.
- `slo-overview.json`: disponibilidad de las sondas por target en las
  ventanas 5m, 1h y 6h (ver «SLOs y burn rate»).

Para cambiarlos: edita el JSON y despliega; lo que se edite en la UI no
sobrevive al siguiente arranque.

## Alertas y ntfy

Reglas de Prometheus (grupos `basic` e `infrastructure`):

| Alerta | Expresión | `for` | Severidad |
|---|---|---|---|
| `InstanceDown` | `up{job!~"alloy|prometheus.scrape.node"} == 0` | 5m | critical |
| `NodeExporterDown` | `up{job="prometheus.scrape.node"} == 0` | 5m | critical |
| `AlloyDown` | `up{job="alloy"} == 0` | 5m | critical |
| `PrometheusSelfMissing` | `absent(up{job="prometheus"})` | 5m | critical |
| `FilesystemAlmostFull` | `min by (instance, device) (avail / size) < 0.10` (una alerta por dispositivo; sin pseudo-fs ni solo lectura) | 15m | warning |
| `BlackboxProbeFailed` | `probe_success{job=~"blackbox.*"} == 0` | 5m | critical |
| `SystemdUnitFailed` | `node_systemd_unit_state{state="failed"}` filtrada (ver «Unidades systemd») | 5m | warning |
| `GrafanaBackupFailed` | `node_systemd_unit_state{name="grafana-backup.service",state="failed"} == 1` | 5m | warning |
| `FsckFailed` | `node_systemd_unit_state{name=~"systemd-fsck@.*",state="failed"} == 1` | 5m | critical |

El job de node exporter es `prometheus.scrape.node`: Alloy usa por defecto el
nombre completo del componente, no un `job_name` elegido a mano. Los jobs
`alloy` (12345) y `prometheus` (9090) los scrapea Prometheus directamente,
porque si dependieran del remote write de Alloy no habría serie `up` cuando
Alloy se cae.

**Unidades systemd.** Las alertas de unidades se apoyan en el colector `systemd` de node exporter
(`enabledCollectors = [ "systemd" ]`), que expone
`node_systemd_unit_state{name,state,type}`. `SystemdUnitFailed` avisa de
unidades en `failed` con este criterio, para no inundar de ruido del propio
arranque:

```promql
node_systemd_unit_state{state="failed",type=~"service|timer|socket|mount",name!~"user@.*|session-.*|systemd-fsck@.*|.*\\.scope"} == 1
```

- Solo `type` `service`, `timer`, `socket` y `mount`: un target, slice o
  scope en `failed` no representa un servicio roto.
- Se excluyen `user@*` (gestor de usuario), `session-*` y `*.scope`
  (unidades transitorias de sesión) y `systemd-fsck@*`, que tiene su
  propia alerta `FsckFailed` (critical): un fsck fallido indica
  filesystem corrupto o errores de I/O, no un servicio roto, y no debe
  notificarse dos veces.

`GrafanaBackupFailed` se mantiene específica para el backup diario de
Grafana y no aplica esos filtros. Para `grafana-backup.service` disparan las
dos (la genérica no la excluye), con mensajes distintos. El colector se
verifica en el VM test (`vm-enerbyvm`): `curl -s
http://127.0.0.1:9100/metrics | grep '^node_systemd_unit_state'`. El backup
también se verifica en el VM test y a mano con `systemctl status
grafana-backup`.

`FsckFailed` cubre `systemd-fsck@*` con severidad `critical` y la unidad
en el mensaje: revisa `journalctl -u <unidad>` y `dmesg` por errores de I/O
o corrupción antes de reiniciar.

El filtro está fijado por el check `promtool-systemd-alerts`
(`modules/checks/promtool-systemd-alerts.nix`), que escribe las reglas
evaluadas de `enerbyvm` y las prueba con `promtool test rules`:

- `broken.service` failed: `SystemdUnitFailed` no dispara a los 4m
  (`for` de 5m sin cumplir) y sí tras el `for`; así el test fija el `for`.
- `user@1000.service`, `session-1.scope`, un slice failed y una unidad
  sana: no dispara ninguna.
- `grafana-backup.service` failed: `GrafanaBackupFailed` dispara.
- `systemd-fsck@dev-vda1.service` failed: `FsckFailed` dispara y
  `SystemdUnitFailed` no (la exclusión).

```bash
nix build .#checks.x86_64-linux.promtool-systemd-alerts -L
```

- Alertmanager (9093) envía el webhook al puente alertmanager-ntfy
  (`http://127.0.0.1:8000/hook`), que publica en ntfy
  (`http://127.0.0.1:2586`) autenticándose con un token.
- Topic de QA: `enerbyvm-qa-alerts`.

### Auth de ntfy

El acceso anónimo está denegado (`auth-default-access: deny-all`). Existe un
solo usuario, `alertmanager`, con ACL `read-write` sobre
`enerbyvm-qa-alerts`. En producción las credenciales las instala
sops-nix:

- `ntfy-auth-env` (`/run/secrets/ntfy-auth-env`): fichero de entorno de
  systemd con `NTFY_AUTH_USERS`, `NTFY_AUTH_TOKENS` y `NTFY_AUTH_ACCESS`.
- `ntfy-bridge-auth` (`/run/secrets/ntfy-bridge-auth`): YAML con el token
  que el módulo del puente pasa como credencial de systemd
  (`extraConfigFiles`).

Ambos viven cifrados en `modules/system/secrets/ntfy.yaml`. El token se
consigue en el host:

```bash
sudo grep token /run/secrets/ntfy-bridge-auth | awk '{print $2}'
```

Suscribirse (desde tu máquina, con el túnel abierto; pega el token leído
en el host en el paso anterior):

```bash
TOKEN='<token leído en el host>'
curl -s -H "Authorization: Bearer $TOKEN" http://127.0.0.1:2586/enerbyvm-qa-alerts/json
```

Prueba manual (sin esperar a una alerta real; mismo `TOKEN` que arriba):

```bash
curl -H "Authorization: Bearer $TOKEN" -d "prueba de ntfy" http://127.0.0.1:2586/enerbyvm-qa-alerts
```

`/v1/health` sigue siendo público: no expone mensajes y sirve para probes.

Alerta en curso: `http://127.0.0.1:9090/alerts`; silencios y estado:
`http://127.0.0.1:9093`.

### Camino de alerta probado de extremo a extremo

El VM test `vm-enerbyvm` ya no solo comprueba que las unidades arrancan:
recorre alerta -> Alertmanager -> puente -> ntfy (issue #27h). Con
`prometheus-node-exporter.service`, `alertmanager.service`,
`alertmanager-ntfy.service` y `ntfy-sh.service` arriba:

1. Espera `up{job="prometheus.scrape.node"} == 1` (la serie la escribe
   Alloy) para no confundir un `up == 0` inicial con una caída real.
2. Para `prometheus-node-exporter.service`.
3. Espera que `http://127.0.0.1:9093/api/v2/alerts` liste la alerta
   `QAAlertPathTest`.
4. Con el topic ya existente, comprueba que sin credenciales responde
   401/403 (no basta con «no 200»: un 404 también lo sería) y lee el cache
   con
   `curl -s -H 'Authorization: Bearer ...' 'http://127.0.0.1:2586/enerbyvm-qa-alerts/json?poll=1'`
   (poll no consume), verificando `"priority":4`, el tag `red_circle` y el
   título tomado de la anotación `summary`.
5. Rearranca node exporter y espera que desaparezca
   `ALERTS{alertname="QAAlertPathTest"}` en Prometheus.

Ajustes y límites solo de QA, documentados aquí y no aplicados en
producción:

- La regla `QAAlertPathTest` usa `for: 30s` y la misma expresión que
  `NodeExporterDown` (`up{job="prometheus.scrape.node"} == 0`). Las reglas
  reales usan `for: 5m`; esperarlas alargaría el test sin probar más
  camino.
- El push de resolución (`Resolved: ...`, `send_resolved = true`) no se
  espera en el test: Alertmanager respeta `group_interval` (5m en
  producción) antes de notificarlo. Sí se comprueba que la alerta deja de
  evaluarse en Prometheus. Si necesitas verlo ya, lee el topic con tu token
  unos minutos después.
- El test no tiene la clave age del host, así que sustituye las
  credenciales de sops por valores de QA: token fijo
  `tk_qa000000000000000000000000000`. ntfy exige que el usuario esté
  aprovisionado (hash bcrypt) antes de aceptar tokens o ACL, así que el
  test genera en el arranque de la VM un hash desde una contraseña
  aleatoria que se descarta; la autenticación del camino probado es solo
  por token. En producción el fichero de entorno lo instala sops.
  - La contraseña aleatoria se pasa a `mkpasswd` por stdin (`-s`), nunca
    como argumento (visible con `ps`) ni a los logs: el script no usa
    `set -x` y no imprime nada. `/run/ntfy-auth-env` se crea con
    `umask 077` (0600 de root) en tmpfs y el oneshot lo borra al parar
    (`ExecStopPost`), así que el hash no queda en la VM ni en la imagen
    de disco.
  - OQ: el coste bcrypt de producción no se puede verificar desde el
    worktree del test: el hash vive cifrado con sops y aquí no está la
    age key. El test usa coste 10, el default convencional de bcrypt;
    solo afecta a generar/verificar la contraseña efímera, que no forma
    parte del camino probado (autenticación por token).

Reproducirlo:

```bash
nix build .#checks.x86_64-linux.vm-enerbyvm.driver
./result/bin/nixos-test-driver -o /tmp/vm-alert-out
```

Si el test falla en el tramo de ntfy, revisa dentro de la VM
`journalctl -u alertmanager-ntfy` y `journalctl -u ntfy-sh`.

## SLOs y burn rate

El SLO de disponibilidad se mide sobre las sondas blackbox: `probe_success`
vale 1 si el probe HTTP responde 2xx y 0 si falla. Las recording rules no
agregan, así que conservan `instance` (la URL sondeada) y el ratio es por
target:

| Record | Expresión | Ventana |
|---|---|---|
| `slo:probe_availability:ratio_5m` | `avg_over_time(probe_success{job=~"blackbox.*"}[5m])` | 5m |
| `slo:probe_availability:ratio_1h` | `avg_over_time(probe_success{job=~"blackbox.*"}[1h])` | 1h |
| `slo:probe_availability:ratio_6h` | `avg_over_time(probe_success{job=~"blackbox.*"}[6h])` | 6h |
| `slo:probe_samples:count_1h` | `count_over_time(probe_success{job=~"blackbox.*"}[1h])` | 1h |
| `slo:probe_samples:count_6h` | `count_over_time(probe_success{job=~"blackbox.*"}[6h])` | 6h |

Sobre esos ratios hay dos alertas de burn rate (labels `severity` y
`slo: probe_availability`; la descripción incluye `instance` y el valor):

| Alerta | Expresión | `for` | Severidad |
|---|---|---|---|
| `SloFastBurn` | `slo:probe_availability:ratio_1h < 0.99 and slo:probe_samples:count_1h > 50` | 5m | critical |
| `SloSlowBurn` | `slo:probe_availability:ratio_6h < 0.995 and slo:probe_samples:count_6h > 300` | 30m | warning |

`SloFastBurn` avisa de que se agota rápido el presupuesto de error
(>= 1% de fallos en 1h); `SloSlowBurn` detecta una degradación sostenida
(>= 0.5% en 6h). Si un target desaparece de la configuración su serie
caduca y la regla deja de evaluarse; la caída del blackbox exporter la
cubre `InstanceDown`.

### Warm-up y suficiencia de datos

`avg_over_time` promedia solo las muestras que existen en la ventana: no
inventa datos que faltan. Tras arrancar Prometheus o dar de alta un target,
la ventana de 6h está incompleta y un único fallo daría ratio 0, disparando
`SloSlowBurn` en falso (el SLO aún no tiene datos para juzgar). Por eso las
alertas exigen un mínimo de muestras con `count_over_time`:

- `SloFastBurn`: `> 50` muestras en 1h.
- `SloSlowBurn`: `> 300` muestras en 6h.

Las sondas se scrapean cada 1m (no se configura `scrape_interval`, así
que aplica el default de 1m), así que 1h son ~60 muestras y 6h
~360: los umbrales piden ~50 min y ~5 h de datos, tolerando algún scrape
perdido. Con scrape de 15s serían `> 200` y `> 1200`; si cambia el
intervalo, ajusta los umbrales. Efecto práctico: `SloFastBurn` no puede
disparar hasta ~50 min después de que exista la serie y `SloSlowBurn` hasta
~5 h. Durante ese warm-up las caídas reales siguen cubiertas por
`BlackboxProbeFailed` (5m, critical) e `InstanceDown`. Reiniciar
Prometheus no reinicia el warm-up: las muestras persistidas en la TSDB
siguen contando; solo afecta a series nuevas.

El dashboard `slo-overview.json` pinta los tres ratios por target, con el
umbral del SLO marcado en cada panel. Consulta rápida:

```promql
slo:probe_availability:ratio_1h < 0.99
```

### Test de reglas (promtool)

El warm-up está fijado por el check de flake `promtool-slo-tests`
(`modules/checks/promtool-slo.nix`), que escribe las reglas evaluadas de
`enerbyvm` (`services.prometheus.rules`) como `rules.yaml` y las prueba
con `promtool test rules` a intervalos de 1m:

- arranque en frío (10m de `probe_success=0`): ni `SloFastBurn` ni
  `SloSlowBurn` disparan;
- ventana caliente y sana (1h/6h de 1): no disparan;
- 1h sana y 10m caídos: `SloFastBurn` dispara (ratio 0.9, 60 muestras);
- 6h sanas y 2 fallos: `SloSlowBurn` dispara (ratio 357/360, 360 muestras).

```bash
nix build .#checks.x86_64-linux.promtool-slo-tests -L
```

Si se cambian los umbrales, el `scrape_interval` o las expresiones, el test
falla: actualiza los casos a la vez que las reglas.

## Retención

- Prometheus: `services.prometheus.retentionTime = "30d"` (no hay
  `retentionSize` en NixOS 26.11; solo se acota por tiempo).
- Loki: `limits_config.retention_period = "30d"` más el compactor con
  `retention_enabled = true` (sin compactor la retención no se aplica).
- ntfy: `cache-duration = "24h"` (12h por defecto) para los mensajes. El
  módulo de nixpkgs fija `cache-file` en
  `/var/lib/ntfy-sh/cache-file.db` y `attachment-cache-dir` en
  `/var/lib/ntfy-sh/attachments`; ambos sobreviven en el StateDirectory.
- Grafana no retiene métricas; guarda configuración y dashboards en
  `/var/lib/grafana/data/grafana.db`.

ADR-0010 avisa del riesgo de crecimiento sin límite. Ahora está acotado, pero
vigila el disco:

```bash
du -sh /var/lib/prometheus2 /var/lib/loki /var/lib/grafana /var/lib/alertmanager /var/lib/ntfy-sh
```

## Backup de Grafana

Qué respaldar:

- `/var/lib/grafana/data/grafana.db`: usuarios, API keys, anotaciones y
  dashboards creados desde la UI. Desde Grafana 13 la base vive en
  `data/`, no en la raíz de `/var/lib/grafana`.
- `/var/lib/grafana/data`: imágenes y ficheros subidos, si existen (además
  de la base).
- La age key del host (ver `key-custody.md`): sin ella no se descifran los
  secretos. Los secretos en sí están cifrados en git
  (`modules/system/secrets/secrets.yaml`); no se copian de `/run`.

Por qué los dashboards ya son código: el provider de dashboards y los
datasources se provisionan desde Nix con `allowUiUpdates = false`. Restaurarlos
es desplegar la configuración, no restaurar la base de datos.

Timer local (sin servidor externo): `grafana-backup.timer` corre a diario
`sqlite3 .backup` (copia consistente en caliente) y guarda
`/var/backup/grafana/grafana-YYYY-MM-DD.db` (0600, solo root) con retención
de 7 días: se borran los snapshots con más de 7 días. El directorio lo crea
`systemd.tmpfiles`. Si la base no existe, el servicio falla de forma visible
en `systemctl status` en lugar de saltarse en silencio, y dispara la alerta
`GrafanaBackupFailed` a los 5 minutos.

```bash
systemctl list-timers grafana-backup.timer
sudo systemctl start grafana-backup.service   # ejecutar ahora
ls -l /var/backup/grafana
```

Restaurar:

```bash
sudo systemctl stop grafana
sudo cp /var/backup/grafana/grafana-2026-12-21.db /var/lib/grafana/data/grafana.db
sudo chown grafana:grafana /var/lib/grafana/data/grafana.db
# WAL/SHM de la base anterior: si se quedan, sqlite los reproduce.
sudo rm -f /var/lib/grafana/data/grafana.db-wal /var/lib/grafana/data/grafana.db-shm
sudo systemctl start grafana
curl -s http://127.0.0.1:3000/api/health
```

Copia completa manual (con el servicio parado), si se necesita todo el
directorio:

```bash
sudo systemctl stop grafana
sudo tar -czf grafana-$(date +%F).tgz -C /var/lib grafana
sudo systemctl start grafana
```

El backup es local: no protege contra la pérdida del disco. Pendiente una
copia fuera del host.

## Verificación

```bash
systemctl status prometheus grafana loki alloy prometheus-node-exporter \
  alertmanager alertmanager-ntfy ntfy-sh
systemctl list-timers grafana-backup.timer
curl -s http://127.0.0.1:9090/-/ready
curl -s http://127.0.0.1:3100/ready
curl -s http://127.0.0.1:3000/api/health
curl -s http://127.0.0.1:9093/-/ready
curl -s http://127.0.0.1:2586/v1/health
```

En la VM de QA:

```bash
nix build .#nixosConfigurations.enerbyvm.config.system.build.vm -o result-vm
./result-vm/bin/run-enerbyvm-vm
```

Si Loki no recibe logs, revisa que el usuario de Alloy pueda leer el journal
(grupo `systemd-journal`) y la UI de Alloy en `http://127.0.0.1:12345`.

## Estado

- [Hoy] `my.monitoring.enable = true` solo en `enerbyvm`, como QA.
- [Hoy] datasources provisionados, dashboard mínimo versionado,
  Alertmanager + ntfy y backup local de Grafana.
- [Hoy] camino alerta -> Alertmanager -> ntfy probado en el VM test
  `vm-enerbyvm`, incluida la resolución.
- [Hoy] colector systemd verificado en el VM test
  (`node_systemd_unit_state`), `SystemdUnitFailed` acotada a unidades
  service/timer/socket/mount sin las de usuario o transitorias, y
  `FsckFailed` (critical) para `systemd-fsck@*`; filtro y `for` fijados
  con promtool (`promtool-systemd-alerts`).
- [Hoy] sondas HTTP con blackbox exporter para Grafana, Attic y Headscale
  en jobs separados (`blackbox` y `blackbox-insecure`); la de Headscale
  desactiva la verificación TLS solo en QA.
- [Hoy] SLO de disponibilidad por target: recording rules 5m/1h/6h y burn
  rate (`SloFastBurn`, `SloSlowBurn`), dashboard `slo-overview.json` y test
  permanente del warm-up con promtool (`promtool-slo-tests`).
- [Previsto, no probado] servidor real en `enerbyservice`.
- [Hoy] ntfy exige token: en producción lo instala sops; el VM test
  usa un token QA fijo. Retención de 24h.
- Pendiente: dashboards con grafonnet y backup fuera del host.
