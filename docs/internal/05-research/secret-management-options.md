---
status: living
version: 0.1.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0006]
---

# Opciones de gestión de secretos (OQ-002)

## Requisitos

Gratuito o con tier gratuito real, autenticación por **GitHub OIDC**, compatible
con **sops**, self-hosteable, paquete en NixOS y recuperable sin depender de un
proveedor.

## Comparativa

| Opción                          | Coste                             | OIDC                             | Compatible con sops              | NixOS                   | Veredicto                   |
| ------------------------------- | --------------------------------- | -------------------------------- | -------------------------------- | ----------------------- | --------------------------- |
| **sops + age**                  | Gratis                            | No aplica (clave)                | Sí, nativo                       | Paquetes sops/age       | **Base elegida**            |
| **OpenBao** (fork OSS de Vault) | Gratis self-hosted                | Sí: auth JWT/OIDC [V]            | Vía Transit (KMS) [C, verificar] | Revisar empaquetado [?] | **Mejor opción OIDC**       |
| AWS KMS                         | ~1 USD/clave/mes + peticiones [C] | IAM role trust [C]               | Nativo [V]                       | Sí                      | No gratuito                 |
| GCP KMS                         | Free tier limitado [C]            | Workload Identity Federation     | Nativo [V]                       | Sí                      | No elegido                  |
| HCP Vault Secrets               | Tier gratuito existió             | -                                | -                                | -                       | **Descartar: EOL 2025** [V] |
| Infisical                       | Free hasta 5 identidades [V]      | Sí [C]                           | No directo                       | Servicio aparte         | Opcional, no sops           |
| Doppler                         | Free 3 usuarios [V]               | Sí [C]                           | No directo                       | Servicio aparte         | Opcional, no sops           |
| 1Password Secrets               | SaaS                              | Workload identity en preview [V] | No                               | -                       | Descartar                   |
| GitHub Actions secrets          | Gratis                            | No (secreto estático)            | No                               | -                       | Fallback temporal           |

## Recomendación

1. **En reposo:** sops + age. Cero coste, funciona offline, versionado junto al repo y es el único flujo que ya cubre sistema y usuario.
2. **En CI:** GitHub OIDC → OpenBao (rol JWT) → Transit para cifrar/descifrar cuando `enerbyservice` exista. OpenBao es gratuito, open source y evita atarse a AWS/GCP.
3. **Mientras no haya OpenBao:** clave age como secreto de CI (estática, solo temporal).
4. **Descartar** HCP Vault Secrets (EOL), 1Password y cualquier servicio que no hable con sops.

La clave de host sigue saliendo de la SSH host key con ssh-to-age, y los secretos
de usuario se descifran con la clave personal.

## Evidencia

- [V] sops soporta AWS KMS, GCP KMS, Azure Key Vault, HuaweiCloud KMS, age y PGP: https://github.com/getsops/sops
- [V] HCP Vault Secrets EOL: https://support.hashicorp.com/hc/en-us/articles/41802449287955-HCP-Vault-Secrets-End-Of-Life
- [V] OpenBao auth JWT/OIDC: https://openbao.org/docs/auth/jwt
- [V] OpenBao Transit (KMS): https://openbao.org/docs/secrets/transit/
- [V] Free tiers comparados (Infisical 5 identidades, Doppler 3 usuarios): https://envless.cloud/blog/free-secrets-managers-compared
- [?] Soporte exacto de sops para Vault Transit: verificar en implementación.

## Seguimiento

OQ-002. No se elige proveedor cloud hasta que `enerbyservice` exista.
