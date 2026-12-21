---
id: ADR-0009
status: superseded
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: [ADR-0019]
---

# ADR-0009: DNS como código con DNSControl

## Contexto

Se gestionan dominios de la malla, servicios y hosts. Alternativas: octoDNS (YAML/Python) o DNSControl (DSL JavaScript). Los analistas veían mejor encaje de octoDNS en un stack declarativo Nix, pero el operador prefiere DNSControl.

## Decisión

Se adopta DNSControl por decisión del operador. Se reconoce el tradeoff: octoDNS tiene configuración YAML más alineada con Nix; DNSControl ofrece un DSL JS más potente y una sola configuración multi-proveedor.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| octoDNS | Mejor encaje declarativo, pero no es la preferencia del operador. |
| Gestión manual del DNS | No reproducible ni auditable. |

## Consecuencias

**Positivas**: multi-proveedor, revisión del diff antes de aplicar. 
**Negativas**: se escribe JavaScript y se mantiene su toolchain. 
**Riesgo**: credenciales de los proveedores; se inyectan por sops.

## Evidencia y fuentes

[V] https://docs.dnscontrol.org/ · [C] https://octodns.readthedocs.io/

## Seguimiento

TASK: configurar proveedores, preview en CI y aplicación con credenciales sops.
