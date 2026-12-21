---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0001, ADR-0014]
---

# Triaje de Issues del repo nixos-config

## Inventario

| Issue | Fecha | Contenido | Veredicto |
|---|---|---|---|
| #1 | 2026-12-19 | Auditoría NC-01…NC-19 (reproducibilidad, SSH, monolito, zsh, btrfs) | Duplicado: absorbido por #5 |
| #2 | 2026-12-19 | Auditoría multi-agente: 45 hallazgos consolidados | Duplicado: absorbido por #5 |
| #3 | 2026-12-19 | Auditoría integral + interacciones zsh/GRUB/hibernación | Duplicado: #5 debe absorber detalles únicos |
| #4 | 2026-12-20 | Auditoría 360° multi-agente | Duplicado: absorbido por #5 |
| #5 | 2026-12-20 | Hallazgos consolidados finales (1 crítico, 3 altos, 16 medios) | **Épica de seguimiento** |

## Conclusión: no empezar de cero

Las cinco auditorías coinciden en que la configuración **evalúa y despliega
correctamente** en NixOS 26.11: 0 errores de evaluación, 0 opciones inexistentes,
50/50 paquetes válidos, 0 servicios systemd fallidos. La deuda es de
reproducibilidad, seguridad, estructura y detalles de boot. Por tanto se
**migra y reestructura el repo existente** (ADR-0014), no se descarta.

## Detalles únicos que "#5" debe absorber antes de cerrar "#1" - "#4"

- #1: `home-manager.backupFileExtension`; validación de plugins zsh; hibernación sin probar.
- #2: crítica condicional UEFI/GRUB; canal de Home Manager anterior a 26.11 con `home.stateVersion = 26.11`.
- #3: `zsh-vi-mode` 0.12.0 pisa keybindings; comentario falso de `fsIdentifier`; falta `configurationLimit`; symlink read-only de zsh-abbr.
- #4: conflicto Ctrl-R fzf/atuin; btrfs sin `compress=zstd`/`noatime`; sshd escuchando en 0.0.0.0; email personal en identidad git.

## Mapeo a nuestras fases

| Hallazgo | Fase |
|---|---|
| Sin flake/lock; HM por canal | R1 (flake), R4 (HM) |
| SSH con password; sin claves; sin fail2ban | R2, R6 |
| Monolito; duplicaciones NixOS/HM | R2–R4 |
| zsh en tres capas; `compinit` doble; Ctrl-R | R3 |
| Contraseña imperativa; sin secretos | R6 |
| btrfs/GRUB/swap/hibernación | ADR-0017, R5 |
| `allowUnfree` global; toolchain global | R2 |
| Sin CI/README | R0, R7 |

## Acción propuesta (pendiente de aprobación)

1. Mantener #5 abierta como épica y pegar en ella los detalles únicos de #1-#4.
2. Cerrar #1-#4 como `duplicate` enlazando a #5.
3. Ejecutar la migración en R1-R6 y marcar checkboxes de #5 por fase.

No se cierra ni modifica ningún Issue sin confirmación del operador.
