# DNS como código

La zona `enerby.dev` se declara en `dns/zones/enerby.dev.yaml` y se aplica a
Cloudflare con [octoDNS](https://github.com/octodns/octodns) (ADR-0019).
`dns/config.yaml` define la zona y dos providers: `config` (YAML local) y
`cloudflare` (API de Cloudflare, con `pagerules: false` para no tocar Page
Rules ni redirecciones).

## Requisitos y token

Nix con flakes, y un token de API con permiso de edición DNS sobre la zona.
El token vive fuera del repositorio:

```bash
export CLOUDFLARE_API_TOKEN="$(cat ~/.config/sdn/cloudflare-api-token)"
```

Nunca copies el token (ni su valor) al repositorio.

## Flujo

```bash
# Preview: muestra el plan sin tocar Cloudflare (dry-run por defecto).
tools/dns-sync.sh

# Aplicar el plan mostrado.
tools/dns-sync.sh --doit
```

`tools/dns-sync.sh` pasa los argumentos a `octodns-sync`; sin `--doit` es
preview. Antes de aplicar, lee el plan: un sync actúa sobre la zona completa,
no solo sobre lo que cambiaste.

## Volcar la zona actual

Si hay deriva (registros creados a mano en Cloudflare), vuelca el estado real
al YAML antes de editar. Sobrescribe `dns/zones/enerby.dev.yaml`:

```bash
PROVIDER="$(nix build --print-out-paths --no-link nixpkgs#octodns-providers.cloudflare)"
PYTHONPATH="$(
  nix-store -qR "$PROVIDER" | while IFS= read -r path; do
    for site in "$path"/lib/python*/site-packages; do
      [[ -d "$site" ]] && printf '%s:' "$site"
    done
  done
)"
export PYTHONPATH="${PYTHONPATH%:}"
export CLOUDFLARE_API_TOKEN="$(cat ~/.config/sdn/cloudflare-api-token)"

nix shell nixpkgs#octodns nixpkgs#octodns-providers.cloudflare -c \
  octodns-dump --config-file dns/config.yaml --output-dir dns/zones enerby.dev. cloudflare
```

El `PYTHONPATH` es necesario porque `nix shell` no mezcla los entornos Python
de `octodns` y `octodns-providers.cloudflare`; el provider y sus dependencias
viven en cierres separados.

## Qué puede cambiar un sync completo

`--doit` reconcilia la zona entera contra el YAML, así que puede:

- **Borrar** registros que existen en Cloudflare pero no están en el YAML.
- **Actualizar TTLs**: el TTL del YAML es el deseado. `auto-ttl: true` en los
  metadatos representa el TTL automático de Cloudflare (API `ttl=1`), típico
  en registros proxied.
- **Cambiar el estado proxied**: el metadato `octodns.cloudflare.proxied`
  decide si el tráfico pasa por Cloudflare. Si desaparece, el registro queda
  solo DNS y puede exponer el destino real.
- **Borrar o cambiar comentarios** de Cloudflare: `octodns.cloudflare.comment`
  también forma parte del estado deseado.
- **Reagrupar valores** de MX, TXT o CAA: un nombre/tipo es una sola entrada
  con `value` o `values`, nunca claves duplicadas.

Por eso el orden es siempre: volcar si hay deriva, editar, preview, revisar el
plan y solo entonces `--doit`.

## Registro mesh

`mesh.enerby.dev` es un `A` con `192.0.2.10`, una dirección de ejemplo de
RFC 5737 (TEST-NET-1). Sirve como demostración del flujo; sustituye el valor
por la IP real antes de aplicar cambios.
