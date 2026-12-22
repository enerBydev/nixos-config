---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbook: supply chain (SBOM y vulnerabilidades)

> **Estado:** [Hoy] script y workflow para `enerbyvm`. El SBOM se genera y se
> verificó en local; el escaneo con vulnix depende de la red hacia NVD y puede
> quedarse sin reporte (ver [Limitaciones](#limitaciones)). No es un gate de PR.

## Alcance

Genera un SBOM CycloneDX del cierre del toplevel de un host y un reporte de
vulnerabilidades conocidas con vulnix. Da visibilidad sobre lo que compone el
sistema; no es una garantía de seguridad ni una atestación de build.

## Qué genera

El script `tools/supply-chain.sh` escribe en `supply-chain-out/<host>/`
(ignorado por git):

| Archivo | Contenido |
|---|---|
| `sbom.cdx.json` | SBOM CycloneDX 1.4 del cierre de runtime del toplevel. |
| `vulnix.json` | Reporte JSON de vulnix (lista; puede quedar vacío si vulnix falla). |
| `vulnix.err` | Stderr de vulnix: progreso de descarga NVD y errores. |
| `vulnix.status` | Código de salida de vulnix (`vulnix_exit=<n>`). |
| `vulnix-cache/` | Caché local de la base NVD (no se sube como artefacto). |

El workflow sube todo el directorio como artefacto
`supply-chain-enerbyvm-<run_id>` con retención de 30 días.

## Cómo ejecutarlo

Requisitos: Nix con flakes (las herramientas salen de `nixpkgs#sbomnix` y
`nixpkgs#vulnix`).

```bash
./tools/supply-chain.sh                       # enerbyvm, salida por defecto
./tools/supply-chain.sh enerbyvm /tmp/sc       # host y directorio explícitos
```

En CI lo lanza `.github/workflows/supply-chain.yml` (semanal y manual). El
workflow solo tiene `contents: read`.

## Cómo interpretarlo

- **SBOM:** CycloneDX 1.4 con `components` (1575 en la última ejecución local
  de `enerbyvm`), cada uno con `name`, `version`, `purl` y propiedades
  `nix:output_path`/`nix:drv_path`. Sirve para responder "¿qué hay dentro del
  sistema?" y para comparar entre generaciones:
  `jq '.components | length' sbom.cdx.json`.
- **vulnix:** lista de objetos con `name`, `pname`, `version`, `derivation`,
  `affected_by` (CVE activos), `whitelisted`, `cvssv3_basescore` y
  `description`. Un CVSS base alto (≥ 7) merece revisión primero; el score no
  dice si la ruta vulnerable es alcanzable en este host.
- **Códigos de salida de vulnix:** `0` sin avisos; `2` con avisos activos (o
  error de runtime); `1` sin avisos activos pero con hallazgos en whitelist, o
  excepción no controlada. Ante cualquier duda, mirar `vulnix.err` y
  `vulnix.status`: un `vulnix.json` vacío significa que el escaneo no llegó a
  completarse, no que el sistema esté limpio.

## Cadencia

- Automático: lunes 04:00 UTC (`cron: "0 4 * * 1"`).
- Manual: `workflow_dispatch` desde la pestaña Actions.
- Artefactos: 30 días. La caché NVD no se conserva entre runs de CI, así que
  cada ejecución descarga la base de nuevo.

## Limitaciones

- **SBOM sin metadatos de nixpkgs.** Como se le pasa un store path, sbomnix
  avisa: `No nixpkgs metadata source is available for store-path targets`.
  No hay enriquecimiento de metadatos ni CPE heurísticos derivados de nixpkgs.
- **vulnix necesita red y la base NVD.** En el entorno de desarrollo se
  observó `requests.exceptions.ReadTimeout` contra `nvd.nist.gov` (vulnix
  usa un timeout de lectura de 10 s): el escaneo terminó con código 1 y
  `vulnix.json` vacío. En un runner con buena conectividad puede completar,
  pero NVD también limita peticiones.
- **Falsos positivos/negativos.** vulnix compara CPE y versiones de forma
  heurística; no hay análisis de alcanzabilidad.
- **Solo runtime.** Se escanea el cierre de runtime del toplevel, no las
  dependencias de build (`sbomnix --buildtime` existe pero no se usa).
- **Herramientas no fijadas al lock del flake.** `nixpkgs#sbomnix` y
  `nixpkgs#vulnix` resuelven por el registry de Nix, no por `flake.lock`, así
  que las versiones pueden cambiar entre ejecuciones.
- **Sin firma ni procedencia.** No hay atestación SLSA, firma del SBOM ni
  verificación de que el toplevel corresponda a un commit concreto.

## Pendientes

- Fijar sbomnix y vulnix al nixpkgs del flake (o exponerlos en un devShell).
- Cachear la base NVD en CI para acortar el job.
- Triage de hallazgos y, si hace falta, whitelist TOML (`vulnix -w`/`-W`).
- Decidir si algún día debe fallar el job ante CVEs críticos.
