---
status: living
version: 0.1.0
updated: 2026-12-20
owner: enerby
adr: [ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0007, ADR-0008, ADR-0009, ADR-0010, ADR-0011, ADR-0012, ADR-0013]
---

# Matriz del stack

Cada fila es una decisión con su veredicto, motivo, fuente y ADR cuando aplica.
Etiquetas: **[V]** verificado, **[C]** consenso, **[O]** opinión, **[?]** no verificado.
Este documento es la vista consolidada; el ADR es la fuente de verdad de cada decisión.

Leyenda de veredictos: **Mantener**, **Opcional**, **Descartar**, **Diferir**.

## 1. Núcleo, nixpkgs y settings

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| nixos-26.11 stable | Mantener (verificado) | Stable actual confirmada por canal nixos-26.11 @ 278fc09 y VM 26.11 "Zokor" | https://channels.nixos.org/nixos-26.11/git-revision | ADR-0004 |
| nixos-unstable como segunda instancia | Mantener | Allowlist de hojas y devShells | https://nixos.org/releases | ADR-0004 |
| nunca nixpkgs-unstable.follows = nixpkgs | Mantener | Anularía la segunda instancia y la allowlist | https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake | ADR-0004 |
| direnv + nix-direnv | Mantener | Cachea el devShell y conserva el GC root | https://github.com/nix-community/nix-direnv | - |
| nix.settings (experimental-features, trusted-users, sandbox, max-jobs/cores) | Mantener | Sandbox activo por defecto; max-jobs/cores por host | https://nix.dev/manual/nix/latest/command-ref/conf-file | - |
| substituters extra | Mantener con cautela | Una caché controla binarios; solo fuentes de confianza | https://nix.dev/manual/nix/latest/command-ref/conf-file | ADR-0007 |
| overlays allowlist, puros, documentados | Mantener | Evita sombras accidentales sobre el core | https://nix.dev/manual/nix/latest/command-ref/conf-file | ADR-0004 |
| allowUnfreePackages exacto | Mantener | Menor superficie que allowUnfreePredicate o global | https://search.nixos.org/options?query=allowUnfreePackages | - |
| allowUnfreePredicate | Mantener como segundo nivel | Solo para familias cuando el nombre exacto no basta | https://search.nixos.org/options?query=allowUnfreePredicate | - |
| allowUnfree global | Descartar | Afloja la garantía para todos los paquetes | https://search.nixos.org/options?query=allowUnfree | - |
| kernel/drivers desde una sola instancia | Mantener | Módulos out-of-tree deben coincidir con el kernel | https://github.com/NixOS/nixpkgs/blob/master/nixos/doc/manual/configuration/linux-kernel.chapter.md | ADR-0004 |

## 2. Composición y wrappers

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| flake-parts | Mantener | Capa de composición del patrón | https://flake.parts | ADR-0003 |
| import-tree como único loader de modules/ | Mantener | Path-agnostic; upstream canónico denful/import-tree (vic redirige) | https://github.com/denful/import-tree | ADR-0002 |
| Haumea sobre modules/ | Descartar | Segundo loader sobre el mismo árbol: doble carga | https://github.com/nix-community/haumea | ADR-0002 |
| Haumea en árbol auxiliar de datos | Opcional | Fuera del árbol dendritic no hay conflicto | https://github.com/nix-community/haumea | ADR-0002 |
| flakelight | Descartar | Framework que sustituye flake-parts; implicaría rehacer la arquitectura | https://github.com/accelbread/flakelight | ADR-0002 |
| blueprint (numtide) | Descartar | Layout fijo con autoimport; menos flexible que flake-parts + import-tree | https://github.com/numtide/blueprint | ADR-0002 |
| std (divnix) | Descartar | Modelo cells/targets potente pero pesado para este alcance | https://github.com/divnix/std | ADR-0002 |
| digga | Descartar | Framework legado basado en Haumea; menos actividad | https://github.com/divnix/digga | ADR-0002 |
| Loader propio con lib.fileset | Descartar | import-tree ya cubre el caso sin mantener código propio | https://github.com/vic/import-tree | ADR-0002 |
| namaka (snapshots) | Mantener | Usa Haumea internamente; da observabilidad sin cargar modules | https://github.com/nix-community/namaka | ADR-0012 |
| nix-unit | Mantener | Tests unitarios de funciones Nix | https://nix-community.github.io/nix-unit | ADR-0012 |
| nix-wrapper-modules vía flakeModules.default | Mantener | Integración nativa: wrappers, wrapperModules y packages | https://nix-community.github.io/nix-wrapper-modules/ | ADR-0003 |
| follows solo en inputs distintos de nixpkgs-unstable | Mantener | home-manager/flake-parts deben compartir la instancia base | https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake | ADR-0004 |

## 3. Home Manager, usuarios y secretos

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| HM como módulo NixOS + useGlobalPkgs | Mantener | Un cierre, un switch, una sola evaluación de nixpkgs | https://home-manager.dev/manual/unstable/options/nixos/home-manager.html | ADR-0005 |
| useUserPackages = true | Mantener | Paquetes en el perfil del usuario, no del sistema | https://home-manager.dev/manual/unstable/options/nixos/home-manager.html | ADR-0005 |
| home-manager.inputs.nixpkgs.follows = nixpkgs | Mantener | Evita evaluar dos nixpkgs | https://nix-community.github.io/home-manager/nix-flakes/nixos.html | ADR-0005 |
| HM standalone | Opcional | Solo dev o hosts no-NixOS; duplica nixpkgs si no se reusa | https://nix-community.github.io/home-manager/nix-flakes/nixos.html | ADR-0005 |
| nix-darwin | Opcional | Solo si hay Mac | https://github.com/LnL7/nix-darwin | - |
| users.mutableUsers = false | Mantener | Sin esto passwd/useradd rompen el declarativo | https://nixos.org/manual/nixos/stable/ | - |
| hashedPasswordFile | Mantener | Evita el hash en el store; usa /run/secrets | https://nixos.org/manual/nixos/stable/ | ADR-0006 |
| authorizedKeys declarativas | Mantener | Claves públicas en config, privadas por sops | https://nixos.org/manual/nixos/stable/ | ADR-0006 |
| sops-nix + age | Mantener (elegido) | Un flujo para sistema y usuario; módulo HM incluido | https://github.com/Mic92/sops-nix | ADR-0006 |
| agenix | Descartar | Fragmenta el flujo si ya hay sops | https://wiki.nixos.org/wiki/Comparison_of_secret_managing_schemes | ADR-0006 |
| ragenix | Opcional (CLI) | CLI sobre agenix; no cambia el flujo | https://github.com/yaxitech/ragenix | ADR-0006 |
| ssh-to-age | Mantener | Deriva age de la SSH key del host | https://github.com/Mic92/ssh-to-age | ADR-0006 |
| Claves age fuera del repo + creation_rules | Mantener | Separación por host/usuario y rotación | https://github.com/getsops/sops | ADR-0006 |
| Secretos en CI por OIDC | Mantener el principio | Sin credenciales estáticas; proveedor concreto NO VERIFICADO | https://github.com/getsops/sops | ADR-0006 |
| modo 0444 en secretos | Descartar por defecto | Legible por todos; solo con ADR y necesidad real | https://github.com/Mic92/sops-nix | ADR-0006 |
| OpenBao (KMS/OIDC de CI) | Mantener | Ganó el análisis cuantitativo (4.65 vs 3.15), MPL-2.0, módulo NixOS | https://openbao.org | ADR-0020 |
| Infisical | Descartar | Postgres + Redis, funciones EE y sin backend sops | https://infisical.com | ADR-0020 |

## 4. Hosts, hardware, boot y provisioning

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| nixos-hardware | Mantener | Corrige quirks por modelo | https://github.com/NixOS/nixos-hardware | - |
| nixos-facter | Mantener por host físico | Detecta hardware en JSON; complementa, no sustituye | https://github.com/nix-community/nixos-facter | - |
| systemd-boot / GRUB según host | Mantener | systemd-boot es UEFI-only; GRUB cubre BIOS | https://wiki.nixos.org/wiki/Bootloader | - |
| configurationLimit | Mantener | Evita llenar la partición de boot | https://mynixos.com/nixpkgs/option/boot.loader.systemd-boot.configurationLimit | - |
| LUKS + TPM2 (systemd-cryptenroll) | Mantener con matiz | La inscripción TPM2 es paso manual; re-enrolar tras firmware | https://wiki.nixos.org/wiki/Full_Disk_Encryption | - |
| lanzaboote | Opcional | Solo aporta con Secure Boot | https://github.com/nix-community/lanzaboote | - |
| WireGuard / VLAN | Opcional según host | Solo si participa en malla o segmentación | https://mynixos.com/nixpkgs/option/networking.wireguard.interfaces | - |
| NixOS-WSL | Descartar | El operador solo usa Linux; fuera de alcance | https://github.com/nix-community/NixOS-WSL | ADR-0016 |
| nix-darwin | Descartar | No hay Mac | https://github.com/LnL7/nix-darwin | ADR-0016 |
| COSMIC como DE | Mantener | DE elegido; Hyprland descartado; DE opcional por host | https://wiki.nixos.org/wiki/COSMIC | ADR-0015 |
| Hyprland | Descartar | Solo venía de la saga de videos; no es el objetivo | https://hyprland.org | ADR-0015 |
| zsh como shell interactivo | Mantener | Decisión del operador | https://nixos.org/manual/nixos/stable/ | - |
| system-manager | Mantener solo Linux no-NixOS | Módulos NixOS fuera de NixOS | https://github.com/numtide/system-manager | - |
| nixos-rebuild build-vm | Mantener | Prueba barata antes de tocar el host | https://wiki.nixos.org/wiki/NixOS:nixos-rebuild_build-vm | ADR-0012 |
| nixos-anywhere + disko | Mantener | Instalación declarativa por SSH | https://nix.dev/tutorials/nixos/provisioning-remote-machines | - |
| nixos-generators | Mantener | ISO/qcow2/cloud desde el mismo módulo | https://github.com/nix-community/nixos-generators | - |
| OpenTofu | Mantener | Motor de estado | https://opentofu.org/ | - |
| terranix | Mantener | Capa de autoría que genera JSON; no sustituye a OpenTofu | https://terranix.org/ | - |
| DNSControl | Mantener (elegido) | DSL JS multi-proveedor; tradeoff frente a octoDNS asumido | https://docs.dnscontrol.org/ | ADR-0009 |
| octoDNS | Descartar | Mejor encaje declarativo, pero no es la preferencia del operador | https://octodns.readthedocs.io/ | ADR-0009 |
| Backend de estado remoto + credenciales sops | Mantener | Locking y credenciales atómicas | https://github.com/Mic92/sops-nix | ADR-0006 |

## 5. Despliegue, caché y CI

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| Colmena (LAN) | Mantener | Push SSH paralelo y stateless | https://github.com/nix-community/colmena | ADR-0008 |
| comin (cloud/malla) | Mantener | Pull: solo salida a git, atraviesa NAT | https://github.com/nlewo/comin | ADR-0008 |
| deploy-rs | Opcional | Push con rollback automático | https://serokell.io/blog/deploy-rs-nix | ADR-0008 |
| nixos-rebuild --target-host | Mantener (daily/fallback) | Nativo y sin dependencias | https://wiki.nixos.org/wiki/Nixos-rebuild | ADR-0008 |
| remote builders | Mantener | buildMachines + distributedBuilds | https://nix.dev/manual/nix/2.18/advanced-topics/distributed-builds | - |
| nixbuild.net | Opcional | Builder gestionado para picos | https://docs.nixbuild.net/cloud/remote-builds/ | - |
| Attic | Mantener (elegido) | Self-hosted, S3, GC LRU, multi-tenant | https://docs.attic.rs/tutorial.html | ADR-0007 |
| Cachix | Opcional | Gestionado pero externo y de pago | https://docs.cachix.org | ADR-0007 |
| harmonia | Opcional | Solo lectura; GC no verificado | https://github.com/nix-community/harmonia | ADR-0007 |
| Magic Nix Cache | Descartar | Deprecado; free tier terminado en 2025 | https://discourse.nixos.org/t/end-of-life-for-the-free-tier-of-the-magic-nix-cache/59306 | ADR-0007 |
| post-build-hook | Opcional | Sube builds a la caché; añade latencia | https://nix.dev/manual/nix/latest/advanced-topics/post-build-hook | ADR-0007 |
| Determinate Nix Installer | Mantener | Instalación reproducible en CI | https://github.com/DeterminateSystems/nix-installer-action | - |
| release-please | Mantener (propuesto) | Tags, versión y CHANGELOG desde Conventional Commits | https://github.com/googleapis/release-please | ADR-0018 |
| Renovate | Mantener | Stable mensual, unstable semanal, resto agrupado, sin auto-merge de nixpkgs | https://docs.renovatebot.com/modules/manager/nix/ | - |
| nix-fast-build + nix-eval-jobs | Mantener | Eval paralela y build incremental | https://github.com/Mic92/nix-fast-build | - |
| buildbot-nix / garnix / Hercules CI | Opcional | Elegir según operar runners o pagar | https://garnix.io/docs/ci/ | - |
| nix flake check --all-systems --keep-going | Mantener | Puerta mínima de calidad | https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake-check | ADR-0012 |
| vulnix + sbomnix | Mantener periódico | Vulnerabilidades y SBOM; no en cada PR | https://github.com/nix-community/vulnix | - |
| nixpkgs-review | Descartar | Solo aplica si contribuyes a nixpkgs | https://github.com/nix-community/nixpkgs-review | ADR-0013 |

## 6. Observabilidad, red, servidores y contenedores

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| Prometheus + Grafana + Loki | Mantener | Módulos NixOS verificados | https://nixos.org/manual/nixos/unstable/options#opt-services.loki.enable | ADR-0010 |
| Grafana Alloy | Mantener (única ingesta) | Reemplazo oficial de promtail | https://grafana.com/docs/alloy/latest/set-up/migrate/from-promtail | ADR-0010 |
| promtail | Descartar | EOL marzo 2026, sin parches | https://grafana.com/docs/alloy/latest/set-up/migrate/from-promtail | ADR-0010 |
| Vector | Descartar | No hay pipeline complejo ni multi-destino | https://nixos.org/manual/nixos/unstable/options#opt-services.vector.enable | ADR-0010 |
| alertmanager + ntfy | Mantener | Módulos NixOS verificados | https://nixos.org/manual/nixos/unstable/options#opt-services.ntfy-sh.enable | ADR-0010 |
| gotify | Opcional | Alternativa a ntfy | https://nixos.org/manual/nixos/unstable/options#opt-services.gotify.enable | ADR-0010 |
| Matrix para alertas | Descartar (revisar) | Sin módulo NixOS verificado; no se inventa | - | ADR-0010 |
| node_exporter + blackbox_exporter | Mantener | Opciones NixOS verificadas | https://nixos.org/manual/nixos/unstable/options | - |
| smartd / scrutiny | Mantener | Salud de discos | https://nixos.org/manual/nixos/unstable/options#opt-services.scrutiny.enable | - |
| grafonnet | Mantener | Dashboards como código; empaquetado en nixpkgs no verificado | https://github.com/grafana/grafonnet | ADR-0010 |
| retención Loki/Prometheus + backup Grafana | Mantener | Sin retención crecen sin límite | https://grafana.com/docs/loki/latest/operations/storage/retention | ADR-0010 |
| Headscale + tailscale | Mantener | Malla Zero-Trust self-hosted | https://github.com/juanfont/headscale | - |
| Cloudflare como DNS/registrador | Mantener | Proveedor elegido; provider de octoDNS 1.2.0 en nixpkgs | https://developers.cloudflare.com/dns/ | ADR-0019 |
| nftables + fail2ban | Mantener | Firewall y protección de servicios | https://nixos.org/manual/nixos/unstable/options#opt-networking.nftables.enable | - |
| Caddy + security.acme (DNS challenge) | Mantener | TLS automático; DNS challenge sin puerto 80 | https://nixos.org/manual/nixos/unstable/options#opt-security.acme.certs | - |
| blocky + unbound | Mantener | Bloqueo de anuncios y resolver validado | https://nixos.org/manual/nixos/unstable/options#opt-services.blocky.enable | - |
| AdGuard Home | Opcional | Interfaz web a cambio de más peso | https://nixos.org/manual/nixos/unstable/options#opt-services.adguardhome.enable | - |
| srvos | Mantener | Perfiles de servidor de numtide | https://github.com/numtide/srvos | - |
| OpenSSH endurecido | Mantener | PermitRootLogin no, solo claves | https://nixos.org/manual/nixos/unstable/options#opt-services.openssh.enable | - |
| dockerTools | Mantener | Imágenes reproducibles sin extras | https://nixos.org/manual/nixpkgs/stable/#sec-pkgs-dockerTools | - |
| nix2container | Opcional | Mejores capas; no está en nixpkgs consultado: flake/overlay | https://github.com/nlewo/nix2container | - |
| oci-containers | Mantener | Módulo nativo | https://nixos.org/manual/nixos/unstable/options#opt-virtualisation.oci-containers | - |
| Quadlet (podman) | Opcional con quadlet-nix | No existe virtualisation.quadlet en NixOS unstable | https://github.com/Sporif/quadlet-nix | - |
| microvm.nix / kubenix | Opcional | Solo si aislamiento o k8s real lo justifican | https://github.com/microvm-nix/microvm.nix | - |
| libvirtd / Incus / nixos-containers | Opcional por host | Elegir por aislamiento necesario | https://nixos.org/manual/nixos/unstable/options#opt-virtualisation.incus.enable | - |

## 7. Estado, backups y mantenimiento

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| impermanence + home.persistence | Mantener | Root efímero con estado declarado | https://github.com/nix-community/impermanence | ADR-0011 |
| preservation | Opcional | No es drop-in; solo si el mecanismo importa | https://nix-community.github.io/preservation | ADR-0011 |
| restic | Mantener | Módulo NixOS con timer y prune | https://nixos.org/manual/nixos/stable/options#opt-services.restic.backups | ADR-0011 |
| borgbackup | Opcional | Una herramienta por host, no ambas | https://nixos.org/manual/nixos/stable/options#opt-services.borgbackup.jobs | ADR-0011 |
| test de restore automatizado | Mantener (obligatorio) | Un backup sin restore probado no es backup | https://github.com/NixOS/nixpkgs/blob/master/doc/build-helpers/testers.chapter.md | ADR-0011 |
| btrfs + swap + hibernación | Mantener | Subvolúmenes explícitos, swap para resume y prueba ida-vuelta | https://wiki.nixos.org/wiki/Hibernation | ADR-0017 |
| sanoid (ZFS) / snapper (btrfs) | Mantener según FS | Snapshots coherentes | https://nixos.org/manual/nixos/stable/options#opt-services.sanoid | - |
| nix.gc con retención de rollback | Mantener | Usar --delete-generations +N | https://nix.dev/manual/nix/stable/command-ref/nix-collect-garbage.html | ADR-0011 |
| nix.optimise / auto-optimise-store | Mantener con medición | No combinar ambos sin medir espacio/tiempo | https://nix.dev/manual/nix/stable/command-ref/conf-file.html | - |
| configurationLimit | Mantener | Evita boot lleno | https://mynixos.com/nixpkgs/option/boot.loader.systemd-boot.configurationLimit | - |
| system.autoUpgrade / specialisation | Opcional | Solo con ventana y rollback probado | https://nixos.org/manual/nixos/stable/options#opt-system.autoUpgrade.enable | - |
| nix store verify --all | Mantener | Detecta corrupción del store en timer | https://releases.nixos.org/nix/nix-2.36.0/manual/command-ref/new-cli/nix3-store-verify.html | - |
| DR documentado + clave age offline | Mantener (obligatorio) | Sin esto el backup no es recuperable | https://age-encryption.org | ADR-0011 |

## 8. Testing, calidad y DX

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| runNixOSTest | Mantener | Nombre actual; nixosTest es alias | https://github.com/NixOS/nixpkgs/blob/master/doc/build-helpers/testers.chapter.md | ADR-0012 |
| nix-unit | Mantener | Tests de funciones | https://nix-community.github.io/nix-unit | ADR-0012 |
| namaka | Mantener | Snapshots complementarios | https://github.com/nix-community/namaka | ADR-0012 |
| treefmt-nix + git-hooks.nix | Mantener | Formato y hooks reproducibles | https://github.com/numtide/treefmt-nix | ADR-0012 |
| statix / deadnix / nixfmt-rfc-style | Mantener | Lint y formateador oficial | https://github.com/NixOS/nixfmt | ADR-0012 |
| nixd | Mantener | Mejor autocompletado de opciones | https://github.com/nix-community/nixd | ADR-0012 |
| nil | Opcional | Alternativa ligera; no usar ambos LSP | https://github.com/oxalica/nil | ADR-0012 |
| pkgs.testers / runTest | Mantener | Tests de módulos oficiales | https://github.com/NixOS/nixpkgs/blob/master/doc/build-helpers/testers.chapter.md | ADR-0012 |
| nvd + nix-diff | Mantener | Diff de cierres y derivaciones | https://git.sr.ht/~khumba/nvd | - |
| nh, nom, nix-tree, nix-du, comma, nix-your-shell, nix-index-database | Mantener | DX real, todos en nixpkgs | https://github.com/nix-community/nh | - |
| devenv + direnv | Mantener | direnv imprescindible; devenv opcional | https://devenv.sh | - |
| services-flake + process-compose-flake | Opcional | Servicios locales de desarrollo | https://github.com/juspay/services-flake | - |
| Manifiesto tree.json / tryEval por archivo | Opcional (código propio) | No son features de Haumea; script auxiliar si se necesita | https://github.com/nix-community/haumea | ADR-0002 |

## 9. Builders por lenguaje

| Ítem | Veredicto | Por qué | Fuente | ADR |
|---|---|---|---|---|
| Python: uv2nix + pyproject.nix | Mantener | Helper documentado y mantenido | https://pyproject-nix.github.io/uv2nix | - |
| Rust: crane (ipetkov) + rust-overlay | Mantener | nixpkgs#crane es go-containerregistry, no el crane de Rust | https://github.com/ipetkov/crane | - |
| Rust: naersk | Opcional | Alternativa con menos control fino | https://github.com/nix-community/naersk | - |
| JS: buildNpmPackage | Mantener | Helper estándar para npm | https://github.com/NixOS/nixpkgs/blob/master/doc/languages-frameworks/javascript.section.md | - |
| JS pnpm: pnpm.fetchDeps + pnpmConfigHook | Mantener | Soporte oficial en nixpkgs | https://github.com/NixOS/nixpkgs/tree/master/pkgs/build-support/node/fetch-pnpm-deps | - |
| JS bun: bun2nix | Opcional | Solo si el proyecto usa bun | https://github.com/nix-community/bun2nix | - |
| .NET: buildDotnetModule | Mantener | Helper oficial | https://github.com/NixOS/nixpkgs/blob/master/doc/languages-frameworks/dotnet.section.md | - |
| Go: buildGoModule | Mantener | Helper oficial | https://github.com/NixOS/nixpkgs/blob/master/doc/languages-frameworks/go.section.md | - |
| Go: gomod2nix | Opcional | Alternativa de vendorizado | https://github.com/tweag/gomod2nix | - |
| Elixir: mix2nix | Mantener | En nixpkgs | https://github.com/NixOS/nixpkgs/tree/master/pkgs/by-name/mi/mix2nix | - |
| Java: gradle2nix | Mantener | Flake activo | https://github.com/tadfisher/gradle2nix | - |
| Java: mavenix | Descartar | Repo upstream 404 (NO VERIFICADO); usar Maven de nixpkgs | - | - |
| dream2nix (fallback) | Opcional | Cobertura desigual; no como base universal | https://github.com/nix-community/dream2nix | - |
| Haskell, Ruby, PHP, Zig, OCaml, Scala/Kotlin, R, Julia, Lua, C/C++ | Diferir | Añadir builder cuando exista el primer proyecto real | https://nixos.org/manual/nixpkgs/stable/ | - |

## Cómo cambiar esta matriz

1. Si la decisión es irreversible o costosa, abre un ADR y actualiza la fila.
2. Si es reversible, actualiza la fila con veredicto y motivo.
3. No borres filas descartadas: cambia el veredicto y conserva el porqué.
