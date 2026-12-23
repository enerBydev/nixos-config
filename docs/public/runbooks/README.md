---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbooks de operación

Procedimientos para desplegar, revertir, recuperar, rotar secretos e instalar
hosts de Synaptic Dendritic Nix. Están escritos para ejecutarse con calma y con
evidencia, no para copiarse a ciegas: cada comando destructivo exige verificar
antes el host y el dispositivo.

> **Estado: pre-alpha.** Solo `enerbyvm` existe en el repositorio. Las marcas
> de cada runbook distinguen lo ejecutable hoy de lo que solo está diseñado:
>
> - **[Hoy]**: probado o ejecutable contra el stack actual del repo.
> - **[Previsto, no probado]**: decidido en ADRs o planificado, pero aún sin
>   implementar ni verificar en este repo.

## Índice

| Runbook | Cuándo usarlo | Estado |
|---|---|---|
| [Deploy](deploy.md) | Aplicar o probar un cambio en un host. | [Hoy] local; push/pull previsto |
| [Deploy Colmena](deploy-colmena.md) | Desplegar `enerbyvm` por push en la LAN con el hive de Colmena. | Hive [Hoy]; apply previsto |
| [Rollback](rollback.md) | Volver a una generación anterior. | [Hoy] local; snapshots previsto |
| [Disaster recovery](disaster-recovery.md) | Recuperar un host tras perder disco, boot o datos. | Rebuild [Hoy]; restore restic previsto |
| [Secret rotation](secret-rotation.md) | Rotar valores o recipients de sops. | Descifrado [Hoy]; rotación [Previsto] |
| [Key custody](key-custody.md) | Custodiar, respaldar, restaurar y revocar claves age. | [Previsto, no probado] |
| [Backup](backup.md) | Backup restic, retención, restore verificado e impermanencia. | QA en enerbyvm [Hoy]; offsite previsto |
| [Kernel](kernel.md) | Elegir kernel por host y añadir módulos out-of-tree de la misma instancia. | enerbyvm con defaults [Hoy] |
| [Hibernación](hibernation.md) | Verificar swap/resume y probar el round-trip (hibernar y despertar) a mano. | Preflight en enerbyvm [Hoy]; round-trip [Previsto, requiere consola] |
| [Binary cache](binary-cache.md) | Desplegar Attic, generar claves y tokens, retención y GC. | [Previsto, no desplegado] |
| [Remote builders](remote-builders.md) | Despachar builds a otra máquina y compartir caché. | [Previsto, no probado] |
| [Install host](install-host.md) | Instalar o reinstalar una máquina. | Manual [Hoy]; nixos-anywhere + disko previsto |
| [Observability](observability.md) | Métricas, logs, dashboards y backup de Grafana. | QA en enerbyvm [Hoy]; servidor real previsto |
| [Mesh](mesh.md) | Malla zero-trust con Headscale y cliente Tailscale. | [Previsto, no probado] |
| [Supply chain](supply-chain.md) | SBOM CycloneDX y reporte de vulnerabilidades del cierre de un host. | SBOM [Hoy]; vulnix depende de NVD |

## Ruta rápida

```mermaid
flowchart TD
  A[Algo falla] --> B{¿Arranca el sistema?}
  B -- No --> C[Rollback desde GRUB o DR]
  B -- Sí --> D{¿Cambió algo recientemente?}
  D -- Sí --> E[Rollback]
  D -- No --> F[Disaster recovery]
```

## Reglas antes de ejecutar

1. **Identifica el host.** `hostname` y la configuración que vas a desplegar
   deben coincidir. Nunca apliques `enerbyvm` a una máquina física.
2. **Identifica el disco.** `lsblk -d -o NAME,SIZE,MODEL,SERIAL` antes de
   cualquier comando que escriba particiones.
3. **Un cambio, una generación.** Despliega un commit identificable y anota la
   generación resultante.
4. **Rollback no es backup.** Una generación vuelve el sistema y la config de
   usuario; no devuelve datos, bases de datos ni estado de `/var`.
5. **Nada secreto en la documentación.** Sin claves, tokens, contraseñas ni IPs
   privadas. Solo placeholders como `<host>`, `<repo>` o `<target>`.
6. **Si no sabes, para.** Consola física o serial antes que un comando
   irreversible.

## Documentación relacionada

- [Primeros pasos](../getting-started.md) y [Hosts](../hosts.md).
- [Configuración](../configuration.md).
- [Modelo de ramas y releases](../../internal/02-decisions/ADR-0018-modelo-de-ramas-y-releases-con-tags-y-changelog.md).
- [Contribuir](../../../CONTRIBUTING.md).