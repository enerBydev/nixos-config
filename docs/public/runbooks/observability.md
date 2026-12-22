---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbook: observabilidad

> **Estado:** [Hoy] stack habilitado como QA en `enerbyvm`. El servidor real
> (`enerbyservice`) y los perfiles server son [previsto, no probado]. Diseño en
> ADR-0010: Prometheus + Grafana + Loki con Grafana Alloy; Vector y Matrix
> descartados.

## Alcance

Un solo stack de observabilidad para el host: métricas (Prometheus), logs
(Loki) y visualización (Grafana), con Alloy como única ingesta. Este slice no
incluye Alertmanager ni alertas ntfy.

## Componentes y puertos

Todo escucha en `127.0.0.1`; ningún módulo abre puertos en el firewall.

| Servicio | Puerto | Función | Datos |
|---|---|---|---|
| Grafana | 3000 | UI y dashboards | `/var/lib/grafana` (`grafana.db`) |
| Prometheus | 9090 | Métricas (retención 30d) | `/var/lib/prometheus2` |
| node exporter | 9100 | Métricas del host | — |
| Loki | 3100 HTTP / 9096 gRPC | Logs (retención 30d) | `/var/lib/loki` |
| Alloy | 12345 | Ingesta: journal → Loki, node exporter → Prometheus | `/var/lib/alloy` |

Alloy envía las métricas del node exporter a Prometheus con remote write
(`--web.enable-remote-write-receiver`), no con scrape directo.

## Acceso por túnel SSH

Nunca se expone el stack a la red; se accede desde tu máquina:

```bash
ssh -N -L 3000:127.0.0.1:3000 \
       -L 9090:127.0.0.1:9090 \
       -L 3100:127.0.0.1:3100 \
       enerby@enerbyvm
```

Luego abre `http://127.0.0.1:3000` (Grafana), `http://127.0.0.1:9090`
(Prometheus) y `http://127.0.0.1:3100/ready` (Loki).

Grafana arranca con `admin` / `admin` en este QA: cambia la contraseña en el
primer acceso. Antes del servidor real debe venir de sops.

## Retención

- Prometheus: `services.prometheus.retentionTime = "30d"`.
- Loki: `limits_config.retention_period = "30d"` más el compactor con
  `retention_enabled = true` (sin compactor la retención no se aplica).
- Grafana no retiene métricas; guarda configuración y dashboards en
  `grafana.db`.

ADR-0010 avisa del riesgo de crecimiento sin límite. Ahora está acotado, pero
vigila el disco:

```bash
du -sh /var/lib/prometheus2 /var/lib/loki /var/lib/grafana
```

## Backup de Grafana

Qué guardar: `/var/lib/grafana` (`grafana.db` y `data/`) y, si existen,
dashboards provisionados como código (grafonnet está previsto, aún no
implementado).

Copia consistente de SQLite en el QA (con el servicio parado):

```bash
sudo systemctl stop grafana
sudo tar -czf grafana-$(date +%F).tgz -C /var/lib grafana
sudo systemctl start grafana
```

Restaurar: parar Grafana, sustituir el directorio por el del backup, arrancar y
comprobar `/api/health`. No hay job de backup automatizado en este slice.

## Verificación

```bash
systemctl status prometheus grafana loki alloy prometheus-node-exporter
curl -s http://127.0.0.1:9090/-/ready
curl -s http://127.0.0.1:3100/ready
curl -s http://127.0.0.1:3000/api/health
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
- [Previsto, no probado] servidor real en `enerbyservice`.
- Pendiente: datasources provisionados, dashboards con grafonnet,
  Alertmanager + ntfy, `secret_key` de Grafana desde sops y backup
  automatizado.
