---
id: ADR-0016
status: accepted
version: 0.1.0
updated: 2026-12-21
owner: enerby
deciders: [enerby]
supersedes: []
superseded_by: []
---

# ADR-0016: Solo plataformas Linux

## Contexto

El operador solo usa y trabaja en Linux. La lista inicial incluía WSL y darwin como soporte posible.

## Decisión

Plataformas soportadas: `x86_64-linux` (obligatoria) y `aarch64-linux` (opcional para cloud/ARM). WSL, darwin y system-manager quedan fuera de alcance hasta nuevo ADR. `modules/parts.nix` declara solo esos sistemas.

## Alternativas consideradas

| Alternativa | Por qué se descarta |
|---|---|
| NixOS-WSL | No se usa; añade módulos condicionales y tests que nadie corre. |
| nix-darwin | No hay Mac. |
| system-manager | No hay hosts Linux no-NixOS hoy. |

## Consecuencias

**Positivas**: matriz de plataformas mínima, menos ramas condicionales, CI más rápida.
**Negativas**: si aparece un host WSL/Mac habrá que abrir un ADR y rehacer parts.nix.
**Neutrales**: HM sigue siendo multiplataforma por sí mismo.

## Evidencia y fuentes

[O] Preferencia y entorno real del operador. [V] Documentación: nixos.org/manual/nixos/stable/

## Seguimiento

Actualizar SPEC-03 y la matriz del stack.
