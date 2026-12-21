---
id: ADR-0019
status: accepted
version: 0.1.0
updated: 2026-12-21
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0019: DNS como código: evaluación octoDNS frente a DNSControl

## Contexto

Se necesita gestionar zonas de la malla y de los servicios desde git. ADR-0009 eligió DNSControl por preferencia del operador, pero se pidió un análisis a fondo que demostrara con hechos cuál conviene. Evidencia recogida: DNSControl es un binario Go único con DSL JavaScript y 85 providers/registradores integrados (README oficial, nixpkgs 5.12.0). octoDNS es Python, configuración YAML, providers como paquetes separados (39 repos de la org; nixpkgs empaqueta `octodns` y providers individuales como cloudflare, bind, desec, ddns), soporta registros dinámicos (docs) y está en nixpkgs 1.22.0. Ambos hacen preview/diff antes de aplicar y ambos soportan multi-provider.

## Decisión

Recomendación: adoptar octoDNS para este proyecto, con la condición de que el registrador y el host DNS reales tengan provider mantenido. Motivo: YAML generado desde Nix es más declarativo y auditable que un DSL JavaScript, los providers se componen como paquetes Nix exactos, y el soporte de registros dinámicos cubre casos que DNSControl resolvería con código imperativo. DNSControl queda como alternativa si el provider necesario solo existe ahí. ADR-0009 se marcaría como superseded solo si el operador acepta esta propuesta.

## Alternativas consideradas

| Alternativa | Hechos a favor | Hechos en contra |
|---|---|---|
| octoDNS | YAML, providers modulares en nixpkgs, dynamic records | Menos providers en total, Python |
| DNSControl | 85 providers, binario único, JS expresivo | DSL imperativo, no es YAML, un lenguaje más |
| OpenTofu DNS provider | Ya hay OpenTofu para infra | Estado y credenciales mezclados con DNS |

## Consecuencias

**Positivas**: config declarativa y generable desde Nix; providers mínimos instalados.
**Negativas**: si el provider elegido no existe, habría que volver a DNSControl o usar OpenTofu.
**Riesgo**: credenciales de DNS; se inyectan por sops.

## Evidencia y fuentes

[V] https://github.com/StackExchange/dnscontrol (README: 85 providers). [V] https://octodns.readthedocs.io/ (Dynamic Record Support). [V] nixpkgs: dnscontrol 5.12.0, octodns 1.22.0 vía nix-super-skill. [V] https://github.com/octodns/octodns.

## Seguimiento

OQ-022: inventario de registrador y host DNS reales antes de aprobar.
