---
status: living
version: 0.1.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0020]
---

# Infisical vs OpenBao: análisis cuantitativo

## 1. Pregunta y método

¿Cuál conviene como KMS/OIDC para los secretos de CI y de la malla? Se comparan hechos
verificados (licencia, stack, RAM medida, módulo NixOS, compatibilidad sops) y se
aplica un modelo de puntuación ponderada 1-5. La incertidumbre se mide con Monte
Carlo: 100 000 iteraciones, ruido log-normal sobre los pesos (sigma = 0.35) y ruido
uniforme de ±0.5 sobre los puntajes, con RNG reproducible (semilla 20261221).
El resultado no es una verdad objetiva: es la **estabilidad del ranking** ante la
incertidumbre de pesos y puntajes.

## 2. Hechos verificados

| Dimensión | Infisical | OpenBao | Fuente |
|---|---|---|---|
| Licencia | MIT core + módulos enterprise propietarios | MPL-2.0 | GitHub API [V], SelfHostAtlas [V] |
| Gobernanza | Infisical Inc. | OpenSSF / Linux Foundation | PiStack [V] |
| Stack | TypeScript/Node + PostgreSQL + Redis | Go, binario único (Raft) | SelfHostAtlas [V] |
| RAM mínima documentada | 4 GB (lectura de 4-8 GB upstream) | 256 MB estimado | SelfHostAtlas [V] |
| RAM idle medida | ~995 MB | ~20 MB | SelfHostAtlas, Ubuntu 26.04 [V] |
| Modelo | Projects x environments, dashboard | Secrets engines por path, políticas | SelfHostAtlas [V] |
| Llegada a apps | CLI, Agent, SDKs, K8s operator, syncs | HTTP API y CLI tras auth (AppRole, K8s, JWT/OIDC, LDAP) | SelfHostAtlas [V] |
| Secretos dinámicos | Sí, en planes pagos | Sí, nativo | SelfHostAtlas [V] |
| NixOS | Solo CLI 0.45.19; sin módulo de servidor encontrado | openbao 2.7.3 + services.openbao | nix-super-skill sobre nixpkgs [V] |
| Actividad | 34.3k estrellas, push 2026-12-21 | 9.7k estrellas, push 2026-12-19 | GitHub API [V] |
| Sops | Sin backend nativo | Compatible vía Vault Transit | docs sops/OpenBao [C] |
| UI | Dashboard completo | UI básica | SelfHostAtlas [V] |
| Unseal | No requiere | Requiere unseal tras reinicio | SelfHostAtlas [V] |

## 3. Modelo de decisión

| ID | Criterio | Peso | OpenBao | Infisical | Justificación |
|---|---|---|---|---|---|
| C1 | Compatibilidad con sops / Transit KMS | 20% | 5 | 2 | Nuestro stack entero es sops-nix; OpenBao mantiene la API Transit de Vault que sops entiende [C]. Infisical no es backend de sops [C]. |
| C2 | OIDC desde GitHub Actions | 10% | 5 | 4 | OpenBao documenta auth JWT/OIDC [V]. Infisical tiene SSO/OIDC [C], pero el flujo exacto para machine identities desde GitHub queda [?]. |
| C3 | Simplicidad operativa self-hosted | 15% | 4 | 2 | OpenBao: binario único, Raft, ~20 MB idle medidos [V], aunque exige unseal tras reinicio. Infisical: servidor + PostgreSQL + Redis, ~995 MB idle medidos [V]. |
| C4 | Empaquetado y módulo NixOS | 10% | 5 | 2 | openbao 2.7.3 y services.openbao existen en nixpkgs [V]. De Infisical solo está el CLI 0.45.19; no encontramos módulo de servidor [V]. |
| C5 | Seguridad y auditoría | 10% | 5 | 4 | OpenBao hereda audit devices, policies, seal/unseal y HA de Vault [C]. Infisical tiene controles y audit logs, con funciones premium [C]. |
| C6 | Capacidades de gestión de secretos | 10% | 5 | 5 | OpenBao: motores KV, Transit, PKI, SSH, DB, AWS [V docs]. Infisical: plataforma amplia (secrets, PKI, SSH, scanning, syncs) con gating EE [V]. |
| C7 | UI y experiencia de desarrollo | 5% | 2 | 5 | Infisical tiene dashboard y SDKs pulidos [V]; OpenBao es CLI-first con UI básica [C]. |
| C8 | Coste y lock-in | 10% | 5 | 3 | OpenBao es OSS completo MPL-2.0 [V]. Infisical es MIT core con módulos enterprise propietarios [V]. |
| C9 | Madurez y actividad | 5% | 4 | 5 | Infisical 34.3k estrellas y push diario; OpenBao 9.7k y activo, respaldado por la Linux Foundation [V]. |
| C10 | Licencia y gobernanza | 5% | 5 | 3 | MPL-2.0 bajo OpenSSF/LF [V] frente a MIT core + EE de una empresa [V]. |

Puntaje ponderado (0-5):

- **OpenBao: 4.65**
- **Infisical: 3.15**

## 4. Monte Carlo (100 000 iteraciones)

| Métrica | OpenBao | Infisical |
|---|---|---|
| Media | 4.55 | 3.13 |
| IC 95% (p2.5 - p97.5) | 4.35 - 4.73 | 2.79 - 3.46 |
| Probabilidad de ganar | 100.0% | 0.0% |

Empates: 0 de 100000.

## 5. Sensibilidad

| Escenario | OpenBao | Infisical | Gana |
|---|---|---|---|
| Base (pesos actuales) | 4.65 | 3.15 | OpenBao |
| Sin sops como criterio | 4.56 | 3.44 | OpenBao |
| UI/DX x6 | 4.12 | 3.52 | OpenBao |
| Operación x2 | 4.57 | 3.00 | OpenBao |
| Pesos iguales | 4.65 | 3.15 | OpenBao |

Punto de ruptura del peso de sops: ninguno en 0..80. Es decir, el ranking no depende de
que sops sea el criterio principal.

## 6. Interpretación

OpenBao gana por cuatro razones que se refuerzan: es compatible con el flujo sops
que ya tenemos, opera en un binario con dos órdenes de magnitud menos RAM, tiene
módulo NixOS propio y no gatea funciones detrás de una edición de pago. Infisical
gana en UI, SDKs e integraciones, y sería la elección si el usuario principal fuera
una persona editando secretos a mano o si se usara su nube gestionada.

Nota de sesgo: parte de las comparativas públicas las publica la propia Infisical
(es su página de comparación). Los números de RAM vienen de mediciones de terceros
en Ubuntu 26.04 y son indicativos, no un benchmark formal.

## 7. Veredicto

**OpenBao** para nuestra infraestructura NixOS. Infisical queda como alternativa
si el criterio dominante pasa a ser la experiencia del desarrollador o se adopta su
SaaS. No se despliega nada todavía: sops + age cubre el presente y OpenBao entra
cuando `enerbyservice` exista.

## 8. Evidencia

- https://github.com/openbao/openbao
- https://github.com/Infisical/infisical
- https://openbao.org/docs/auth/jwt
- https://openbao.org/docs/secrets/transit/
- https://selfhostatlas.com/compare/infisical-vs-openbao
- https://hyscaler.com/insights/infisical-selfhosted
- https://www.pistack.xyz/posts/2026-11-24-openbao-vs-vault-vs-infisical-secrets-management-license-fork/
- https://infisical.com/compare/infisical-vs-openbao (fuente del propio vendor)
