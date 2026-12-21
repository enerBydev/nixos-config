---
id: ADR-0010
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0010: Observabilidad: Grafana + Alloy, sin Vector ni Matrix

## Contexto

El stack inicial incluía Vector y alertas por Matrix. promtail está en EOL (marzo 2026) y Grafana Alloy es su reemplazo oficial. No se encontró un módulo NixOS verificado para integrar Matrix.

## Decisión

Prometheus + Grafana + Loki con Grafana Alloy como única ingesta. Vector se descarta. Alertas con Alertmanager + ntfy (gotify opcional). La integración de Matrix para alertas se descarta hasta que exista un módulo NixOS verificado. Dashboards con grafonnet; retención de Loki/Prometheus y backup de Grafana.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| Vector | No se necesita un pipeline complejo/multi-destino. |
| promtail | EOL y sin parches de seguridad. |
| Matrix para alertas | Sin módulo NixOS verificado; no se inventa. |
| ntfy (elegido) | Módulo NixOS verificado, self-hosted y simple. |

## Consecuencias

**Positivas**: una sola tubería de logs, menos superficie. 
**Negativas**: Matrix queda fuera; si se necesita, habrá que usar un bot externo (no declarativo). 
**Riesgo**: sin retención, Loki y Prometheus crecen sin límite.

## Evidencia y fuentes

[V] https://grafana.com/docs/alloy/latest/set-up/migrate/from-promtail · [V] https://nixos.org/manual/nixos/unstable/options#opt-services.ntfy-sh.enable · [V] https://github.com/grafana/grafonnet

## Seguimiento

OQ-004: ¿hay módulo NixOS de Matrix? Revisar anualmente.
