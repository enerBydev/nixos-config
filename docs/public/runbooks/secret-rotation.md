---
status: draft
version: 0.2.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0006]
---

# Runbook: rotación de secretos

> **Estado: parcial.** sops-nix está integrado en `enerbyvm` y el descifrado con
> la clave de operador está comprobado (`sops -d ... > /dev/null`). La rotación
> de recipients (`sops updatekeys`) y el despliegue en un host con clave propia
> todavía no se han ejercitado de punta a punta (TASK-027).

## 1. Lo que existe hoy

| Pieza | Estado real |
|---|---|
| `.sops.yaml` (raíz) | Una `creation_rule` para `modules/system/secrets/secrets.yaml$` con un único recipient age. |
| `modules/system/secrets/secrets.yaml` | Cifrado con sops 3.13.3; hoy contiene `demo` y `user-password`. |
| `modules/system/secrets/default.nix` | `my.sops.enable`; `sops.age.keyFile = "/var/lib/sops-nix/age.key"`; `sops.defaultSopsFile`; `demo` (0400); `user-password` (0400, `neededForUsers`). |
| Clave de host | `/var/lib/sops-nix/age.key`, fuera del repo y del store. Se provisiona a mano: no hay script en el repo. |
| Clave de operador | `~/.config/sops/age/keys.txt` en la máquina de desarrollo. Nunca en git. |
| Secretos en ejecución | `demo` → `/run/secrets/demo`; `user-password` → `/run/secrets-for-users/user-password`. |
| CI | Sin clave. ADR-0020 prevé OpenBao con OIDC. |
| Hosts | Solo `enerbyvm`; su test de VM desactiva sops porque no tiene la clave. |

Los recipients públicos están en `.sops.yaml`. Las claves privadas no se
versionan: inventario, backup y recuperación en [Key custody](key-custody.md).

## 2. Dos rotaciones distintas

sops cifra cada valor con una *data key*; la data key se cifra a su vez para cada
recipient. Por eso hay dos operaciones:

| | Rotar el **valor** | Rotar los **recipients** |
|---|---|---|
| Qué cambia | El contenido del secreto. | La data key re-cifrada para cada clave. |
| Comando | `sops edit` / `sops set` | `sops updatekeys -y <archivo>` |
| Cuándo | Filtración, cambio en el origen, revocación. | Alta o baja de host u operador. |
| Qué **no** arregla | No retira el acceso a las copias antiguas de git. | No cambia el valor: si se filtró, no basta. |
| Verificación | `sops -d` y el host. | Cada recipient descifra; el retirado, no. |

**Regla de oro:** `sops updatekeys` no rota valores. Si una clave con acceso se
comprometió, hay que rotar también todos los valores que esa clave podía leer:
las versiones antiguas siguen en el historial de git.

## 3. Preparar sops

Todavía no hay devShell con sops (TASK-006). Con el nixpkgs del `flake.lock`:

```bash
nix shell --inputs-from . nixpkgs#sops -c sops --version
```

Los comandos siguientes abrevian esa invocación como `sops`. Ejecuta siempre
desde la raíz del repo y con rutas relativas: `path_regex` casa contra la ruta
tal cual se pasa.

## 4. Rotar un valor

1. **Revoca primero el valor viejo** donde se emitió (token, contraseña, clave) y
   genera el nuevo.
2. Edita el archivo cifrado:

   ```bash
   nix shell --inputs-from . nixpkgs#sops -c sops edit modules/system/secrets/secrets.yaml
   ```

   O fija una clave concreta (el valor queda en el historial de shell):

   ```bash
   nix shell --inputs-from . nixpkgs#sops -c sops set modules/system/secrets/secrets.yaml \
     '["user-password"]' '"<hash-nuevo>"'
   ```

3. Verifica que descifra antes de commitear:

   ```bash
   nix shell --inputs-from . nixpkgs#sops -c sops -d modules/system/secrets/secrets.yaml > /dev/null && echo OK
   ```

4. Commit, despliegue y verifica en el host (§9).

Nunca escribas el valor en claro en este runbook, en un issue o en un chat.

## 5. Rotar recipients con `updatekeys`

1. Edita `.sops.yaml` con las claves **públicas** que deben quedar.
2. Re-cifra la data key de cada archivo afectado:

   ```bash
   nix shell --inputs-from . nixpkgs#sops -c sops updatekeys -y modules/system/secrets/secrets.yaml
   ```

3. Verifica con una clave que se queda: `sops -d <archivo> > /dev/null`.
4. Verifica que una clave retirada ya **no** descifra (desde ese host, con su
   clave). Si sigue descifrando, la regla no se aplicó al archivo.
5. Commit y despliegue en todos los hosts afectados.

`updatekeys` pide confirmación si hay cambios; `-y` los acepta.
`sops filestatus <archivo>` muestra si está cifrado y con qué formato.

## 6. Reglas por grupo o host

Hoy hay una sola regla y un solo recipient. Para separar grupos se añaden reglas
al `.sops.yaml` sin tocar la existente:

```yaml
creation_rules:
  # Regla vigente: no cambies su recipient fuera de un issue de rotación.
  - path_regex: modules/system/secrets/secrets\.yaml$
    age: <recipient-actual>

  # Ejemplos de separación. Las reglas específicas van ANTES de las genéricas:
  # sops aplica la primera que coincide con la ruta.
  - path_regex: modules/system/secrets/hosts/enerbyvm\.yaml$
    age: <host-enerbyvm>,<operador>
  - path_regex: modules/system/secrets/groups/shared\.yaml$
    age: <operador>,<host-enerbyvm>,<host-enerbyservice>
  - path_regex: modules/system/secrets/ci\.yaml$
    age: <operador>          # CI: KMS/OIDC cuando exista (ADR-0020)
```

Reglas prácticas:

- Ancla con `$` y escapa el punto (`\.yaml$`); evita reglas solapadas.
- Un archivo cifrado para N recipients lo puede leer **cualquiera** de ellos:
  separar por grupo solo protege si cada archivo lista solo a quien lo necesita.
- Prueba la regla cifrando un archivo de juguete y mirando el recipient de su
  metadata, o con `sops filestatus`.
- Alta o recuperación de un host: añade su recipient a la regla que le
  corresponda, `sops updatekeys` en sus archivos y verifica en el host. El
  detalle está en [Key custody](key-custody.md).

## 7. Compromiso de una clave

Orden, con al menos un recipient sano en todo momento:

1. Contén: retira el recipient comprometido de `.sops.yaml`.
2. `sops updatekeys` en todos los archivos que esa clave podía leer.
3. Rota **todos los valores** que podía leer (§4): la clave vieja sigue
   descifrando las versiones antiguas de git.
4. Sustituye la clave (host reconstruido o clave de operador nueva) y borra la
   comprometida de sus ubicaciones y copias.
5. Revisa logs y accesos del host o de la máquina afectada.

Si la comprometida es la única clave que descifra, no la borres hasta tener otra
que descifre: primero añade la nueva, `updatekeys`, verifica y después retira la
vieja.

## 8. Revocar un host

1. Retira su recipient de las reglas que le daban acceso.
2. `sops updatekeys` en todos los archivos afectados.
3. Rota todos los valores que el host podía leer.
4. Borra `/var/lib/sops-nix/age.key` del host (o reconstruye el disco).
5. Si el host sigue en servicio, reinstálalo con una clave nueva.
6. Revisa qué servicios usaban esos secretos y si hay que invalidarlos fuera.

## 9. Verificar tras desplegar

En desarrollo:

```bash
nix shell --inputs-from . nixpkgs#sops -c sops -d modules/system/secrets/secrets.yaml > /dev/null && echo OK
```

En el host:

```bash
ls -l /run/secrets /run/secrets-for-users
sudo stat -c '%U:%G %a %n' /run/secrets/demo /run/secrets-for-users/user-password
journalctl -b | grep -i sops
```

Espera `root:root 400` en ambos secretos y ningún error de activación. Abre una
sesión nueva de `enerby` (TTY o SSH) **sin cerrar la actual** para comprobar el
login.

## 10. Riesgo con `mutableUsers = false`

Con sops activo, `modules/system/core/user.nix` fija
`users.mutableUsers = false` y
`hashedPasswordFile = /run/secrets-for-users/user-password`. Si falta la clave
o el secreto no se descifra, `enerby` se queda sin contraseña usable y
`passwd` no lo arregla de forma duradera: la siguiente activación vuelve a
imponer lo declarado. El test de VM desactiva sops, así que **no** cubre este
fallo.

Antes de tocar claves o el secreto:

- Consola física o serial abierta (en la VM, la consola de virt-manager).
- Una sesión de root ya abierta y una generación anterior arrancable en GRUB.
- Un ISO de rescate de NixOS a mano.
- No reinicies hasta verificar el login nuevo.

No asumas que la consola de root te salvará: comprueba que puedes entrar en ella
**antes** del cambio. Rescate típico: arranca la generación anterior
([Rollback](rollback.md)) o un ISO, monta el sistema, restaura la clave en
`/var/lib/sops-nix/age.key` y reconstruye
([Disaster recovery](disaster-recovery.md)).

## 11. Contraseña de `enerby` (`user-password`)

- El hash versionado es de **DEMO**: rótalo antes de un host real.
- Genera el hash sin dejar la contraseña en claro en el repo:

  ```bash
  nix shell --inputs-from . nixpkgs#mkpasswd -c mkpasswd -m sha-512
  ```

- Edita solo el archivo cifrado:

  ```bash
  nix shell --inputs-from . nixpkgs#sops -c sops set modules/system/secrets/secrets.yaml \
    '["user-password"]' '"<hash>"'
  ```

- Verifica: `sops -d modules/system/secrets/secrets.yaml > /dev/null`.
- Despliega y prueba el login nuevo antes de cerrar la sesión actual.

Sin sops activo (VM de test) no se aplica nada de esto: `mutableUsers` queda por
defecto.
