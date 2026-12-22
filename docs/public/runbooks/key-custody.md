---
status: draft
version: 0.1.0
updated: 2026-12-21
owner: enerby
adr: [ADR-0006]
---

# Runbook: custodia de claves

> **Estado: [Previsto, no probado].** Hoy existen una clave de operador y una
> clave de host por máquina, pero no hay backup offline formal, ni rotación
> periódica ejercitada, ni separación de recipients por host.

## 1. Inventario

| Clave | Dónde vive | Quién la usa | Estado hoy |
|---|---|---|---|
| age de operador | `~/.config/sops/age/keys.txt` (dev host) | Editar y descifrar secretos | Único recipient de `.sops.yaml` |
| age de host | `/var/lib/sops-nix/age.key` | Descifrar en la activación | Provisionada a mano; fuera de repo y store |
| Backup offline | Custodia física o cifrada | Recuperación si se pierde todo | No existe aún |
| CI | OpenBao por OIDC (ADR-0020) | Secretos de CI | No implementado |
| SSH de host | `/etc/ssh/ssh_host_*` | Acceso SSH | **No** se usa para sops: `sops.age.keyFile` es explícito |

No hay claves privadas en el repo ni en la documentación. Los recipients
públicos están en `.sops.yaml`.

## 2. Quién puede descifrar qué

Hoy hay un único recipient: cualquier persona o máquina con una clave
correspondiente a ese recipient descifra **todos** los secretos. No hay
separación por host.

| Actor | Hoy | Objetivo |
|---|---|---|
| Operador | Todo | Solo los grupos que necesite |
| `enerbyvm` | Todo, si su `/var/lib/sops-nix/age.key` corresponde al recipient | Solo sus secretos |
| CI | Nada | Solo secretos de CI |

Separar por grupo o host reduce el daño de una clave robada, pero un archivo
cifrado para N recipients lo puede leer cualquiera de ellos. Ver
[Secret rotation §6](secret-rotation.md#6-reglas-por-grupo-o-host).

## 3. Backup cifrado offline

Qué guardar:

- La clave privada age de operador (y la de cada host si no se puede regenerar).
- Un registro con fecha, recipient público asociado y qué descifra cada clave.
- **Nunca** en git, en el repo, en un issue ni en texto plano en la nube.

Cómo:

1. Cifra la clave con una passphrase fuerte (o con una clave offline dedicada):

   ```bash
   age -p -o sops-operador-2026-12-21.age ~/.config/sops/age/keys.txt
   ```

2. Guarda **dos copias** en dos sitios distintos, una fuera de casa u oficina.
3. Etiqueta cada copia con la fecha y el recipient público (la clave pública no
   es secreta), nunca con la privada.
4. Guarda la passphrase aparte de la copia: gestor de contraseñas o papel en
   otro lugar.
5. Repite el backup cada vez que rote una clave.

Verificación del backup, sin tocar el original:

```bash
age -d -o /tmp/keys-restored.txt sops-operador-2026-12-21.age
age-keygen -y /tmp/keys-restored.txt    # debe imprimir el recipient de .sops.yaml
rm /tmp/keys-restored.txt
```

## 4. Restauración

En la máquina de desarrollo:

```bash
mkdir -p ~/.config/sops/age
cp /tmp/keys-restored.txt ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt
nix shell --inputs-from . nixpkgs#sops -c sops -d modules/system/secrets/secrets.yaml > /dev/null && echo OK
```

En un host, la clave va en la ruta que declara
`modules/system/secrets/default.nix`:

```bash
sudo install -d -m 700 /var/lib/sops-nix
sudo install -m 400 -o root -g root /tmp/keys-restored.txt /var/lib/sops-nix/age.key
sudo nixos-rebuild switch --flake .#<host>
```

Para una prueba puntual, `SOPS_AGE_KEY_FILE=<ruta>` apunta sops a otra copia sin
mover la clave buena.

## 5. Pérdida de clave

| Caso | Qué hacer |
|---|---|
| Queda otro recipient que descifra | Usa esa clave, añade una nueva con `updatekeys`, retira la perdida y rota los valores. |
| No queda ningún recipient | Los archivos cifrados son irrecuperables: restaura el backup offline o recrea cada secreto en su origen y vuelve a cifrar con claves nuevas. Git no ayuda: solo tiene ciphertext. |
| Se perdió la clave de un host | Restaura su copia en `/var/lib/sops-nix/age.key` o genera una nueva y añádela como recipient. |

Nunca intentes "reparar" a mano un archivo cifrado ni reescribas su metadata
`sops:`.

## 6. Rotación periódica

Cadencia propuesta (política, no automatizada):

- Clave de operador: cada 12 meses y al salir alguien del equipo.
- Clave de host: al reinstalar el host o si sospechas acceso.
- Valores: al revocar una clave con acceso y cuando el origen lo exija.
- Revisa backups y recipients en el mismo cambio de calendario.

Resumen del procedimiento:

1. Genera la clave nueva y su recipient (`age-keygen`).
2. Añádela a las reglas y ejecuta `sops updatekeys -y`.
3. Verifica que descifra con la nueva **antes** de retirar la vieja.
4. Retira la vieja, `updatekeys` otra vez y rota los valores si estuvo expuesta.
5. Haz backup de la nueva y destruye las copias viejas.

## 7. Recuperar un host

Si el host perdió su clave o se reinstaló:

1. Consigue o genera su clave: `age-keygen -o /tmp/host.age` (en el age actual,
   `-pq=false` genera una X25519 clásica como la vigente).
2. Obtén el recipient: `age-keygen -y /tmp/host.age`.
3. Añádelo a la regla del host en `.sops.yaml`, junto al operador.
4. `sops updatekeys -y` en los archivos que el host necesita.
5. Instala la clave en `/var/lib/sops-nix/age.key` (root:root 0400).
6. Despliega y verifica `/run/secrets`.
7. Custodia esa clave o vuelve a hacer backup.

Para retirar un host: [Secret rotation §8](secret-rotation.md#8-revocar-un-host).

## 8. Checklist

- [ ] Sé qué claves existen y quién descifra qué.
- [ ] Hay dos copias offline, cifradas, en dos sitios, y se han probado.
- [ ] La passphrase del backup está aparte.
- [ ] Antes de retirar una clave, otra descifra y se verificó.
- [ ] Tras revocar, se rotaron los valores.
- [ ] Sin claves privadas en git ni en la documentación.
