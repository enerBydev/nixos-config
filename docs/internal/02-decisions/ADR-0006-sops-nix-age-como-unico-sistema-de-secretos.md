---
id: ADR-0006
status: accepted
version: 0.1.0
updated: 2026-12-20
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0006: sops-nix + age como único sistema de secretos

## Contexto

Hay secretos de sistema y de usuario, repartidos por hosts y por la malla, con claves por host y CI. Se quiere un solo flujo. Alternativas: sops-nix y agenix/ragenix.

## Decisión

sops-nix con age como único gestor. Claves fuera del repo (`~/.config/sops/age/keys.txt` o clave SSH del host derivada con ssh-to-age). `.sops.yaml` con `creation_rules` por path/grupo. Se usa también el módulo de Home Manager. En CI, credenciales por OIDC a KMS. agenix y ragenix quedan descartados (ragenix como CLI opcional).

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| agenix | Válido, pero fragmenta el flujo y no aporta ventaja si ya hay sops. |
| ragenix | Es una CLI sobre agenix; no resuelve el flujo unificado. |
| sops-nix (elegido) | Módulos para NixOS y HM, permisos por secreto, age/GPG/KMS. |

## Consecuencias

**Positivas**: un flujo para sistema y usuario; rotación con `sops updatekeys`. 
**Negativas**: si se pierde la clave se pierden los secretos; hay que custodiar claves offline. 
**Riesgo**: un secreto mal descifrado con `mutableUsers = false` deja sin login; mantener consola de respaldo.

## Evidencia y fuentes

[V] https://github.com/Mic92/sops-nix · [V] https://github.com/Mic92/sops-nix/blob/master/modules/home-manager/sops.nix · [V] https://github.com/Mic92/ssh-to-age · [C] https://wiki.nixos.org/wiki/Comparison_of_secret_managing_schemes

## Seguimiento

OQ-002: KMS/OIDC concreto para CI.
