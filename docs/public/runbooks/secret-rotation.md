---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
---

# Runbook: rotación de secretos

> **Estado: [Previsto, no probado].** sops-nix está decidido (ADR-0006) pero
> todavía no está integrado en el flake: no hay `.sops.yaml`, ni clave age, ni
> secretos cifrados en el repo. Los comandos de abajo son el procedimiento
> estándar de sops; no se han ejecutado aquí. Las rutas `secrets/...` son el
> layout previsto.

## Modelo de claves (ADR-0006)

| Clave | Dónde vive | Para qué |
|---|---|---|
| age de usuario | `~/.config/sops/age/keys.txt` | Editar y descifrar desde el dev host |
| age de host | Derivada de la SSH key del host con `ssh-to-age` | Que el host descifre sus secretos |
| age offline | Custodia fuera de línea | Recuperación si se pierde una clave |
| KMS/OIDC de CI | OpenBao (ADR-0020) | CI sin credenciales estáticas |

Solo se versionan archivos cifrados. `.sops.yaml` contiene destinatarios
públicos y `creation_rules` por path, nunca claves privadas.

## Regla de oro

`sops updatekeys` **solo re-cifra las claves de datos para los destinatarios
nuevos**. No cambia el valor del secreto. Si un secreto se filtró, hay que
generar uno nuevo además de re-cifrar.

## 1. Rotar un valor filtrado

```bash
# 1. Revoca el valor en el sistema de origen (token, contraseña, clave).
# 2. Genera el valor nuevo.
# 3. Edita el archivo cifrado:
sops edit secrets/<host>.yaml
#    o fija una clave concreta:
sops set secrets/<host>.yaml '["token"]' '"<valor-nuevo>"'

# 4. Si cambiaron destinatarios, re-cifra:
sops updatekeys secrets/<host>.yaml

# 5. Despliega y verifica.
sudo nixos-rebuild switch --flake .#<host>
```

Nunca escribas el valor en claro en el repo, en un issue o en este runbook.

## 2. Añadir o retirar un host

1. Edita los destinatarios de `.sops.yaml`.
2. Re-cifra cada archivo afectado:

```bash
sops updatekeys secrets/<archivo>.yaml
```

3. Comprueba que descifra un host autorizado:

```bash
sops -d secrets/<archivo>.yaml > /dev/null
```

4. Comprueba que un host retirado ya no descifra, desde ese host y con su clave.
5. Commit y despliegue en los hosts afectados.

Retirar un destinatario no borra el secreto del historial de git: si el host
tuvo acceso, rota también el valor.

## 3. Compromiso de la clave de un host

Un atacante con la clave del host puede leer todos los secretos cifrados para
él. Orden:

1. Retira su destinatario de `.sops.yaml`.
2. `sops updatekeys` en todos los archivos.
3. Rota **todos los valores** que ese host podía leer.
4. Reinstala o reconstruye el host con una clave SSH nueva.
5. Revisa accesos y logs del host.

## 4. Pérdida de una clave

- Si hay copia offline, restáurala en la ruta que espera sops.
- Si no hay copia, los secretos cifrados son irrecuperables (ADR-0006):
  genera claves nuevas y rota todo.
- Mantén el repo intacto: la clave perdida no se recupera editando archivos.

## 5. Verificar tras el despliegue

```bash
ls -l /run/secrets/
# Cada secreto con owner/modo esperados; nunca 0444 por defecto.
sudo systemctl status <servicio-que-usa-el-secreto>
```

En el host, la clave pública age se deriva así:

```bash
ssh-to-age -i /etc/ssh/ssh_host_ed25519_key.pub
```

## 6. Riesgo de bloqueo

Con `users.mutableUsers = false`, un secreto mal desplegado puede dejar sin
login (ADR-0006). Antes de rotar:

- Ten consola física o serial.
- Ten una generación anterior arrancable.
- No cierres la sesión actual hasta verificar la nueva.

Si se bloquea el login: arranca la generación anterior
([Rollback](rollback.md)) o entra por consola de recuperación.