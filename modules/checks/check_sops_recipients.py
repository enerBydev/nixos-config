#!/usr/bin/env python3
"""Verifica la separación de recipients sops por host.

Recorre modules/system/secrets/hosts/**/*.yaml y, para cada fichero:
  - busca la PRIMERA creation_rule de .sops.yaml cuyo path_regex casa con su
    ruta relativa al repo;
  - compara el conjunto de recipients de la metadata sops.age del fichero con
    el conjunto de la lista `age` (separada por comas) de la regla.

Además:
  - falla si hay cualquier *.yaml bajo modules/system/secrets/ que no viva en
    hosts/<host>/ (restos heredados como secrets/legacy.yaml);
  - exige un recipient común a TODOS los ficheros (la clave del operador);
  - exige al menos un recipient exclusivo por host (aislamiento).

Con un solo host se avisa en vez de fallar: el aislamiento entre hosts no es
comprobable, pero el repo sigue siendo válido (decisión documentada aquí).
"""

import argparse
import re
import sys
from pathlib import Path, PurePosixPath

import yaml


def abbr(recipient):
    return recipient if len(recipient) <= 24 else recipient[:21] + "..."


def set_of(names):
    return "{" + ", ".join(abbr(n) for n in sorted(names)) + "}"


def load_rules(sops_yaml):
    data = yaml.safe_load(sops_yaml.read_text(encoding="utf-8")) or {}
    rules = []
    for rule in data.get("creation_rules") or []:
        regex = rule.get("path_regex")
        if not regex:
            continue
        age = rule.get("age") or ""
        if isinstance(age, list):
            age = ",".join(age)
        recipients = {r.strip() for r in age.split(",") if r.strip()}
        rules.append((re.compile(regex), recipients, regex))
    return rules


def file_recipients(path):
    data = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
    entries = (data.get("sops") or {}).get("age") or []
    return {
        entry["recipient"]
        for entry in entries
        if isinstance(entry, dict) and entry.get("recipient")
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sops-yaml", required=True, help="ruta de .sops.yaml")
    parser.add_argument(
        "--secrets-root",
        required=True,
        help="ruta real del directorio modules/system/secrets",
    )
    args = parser.parse_args()

    secrets_root = Path(args.secrets_root)
    rules = load_rules(Path(args.sops_yaml))
    errors = []

    all_yaml = sorted(secrets_root.rglob("*.yaml"))
    host_files = []
    for path in all_yaml:
        rel = path.relative_to(secrets_root).as_posix()
        parts = PurePosixPath(rel).parts
        if parts[0] != "hosts" or len(parts) < 3:
            errors.append(
                f"modules/system/secrets/{rel}: todo *.yaml debe vivir en "
                f"hosts/<host>/ (no en la raíz de secretos ni suelto en hosts/)"
            )
            continue
        host_files.append((path, parts[1], f"modules/system/secrets/{rel}"))

    if not host_files:
        print("ERROR: no hay ficheros cifrados bajo hosts/<host>/", file=sys.stderr)
        return 1

    per_host = {}
    recipient_sets = []
    print(f"sops-per-host: {len(rules)} reglas en .sops.yaml, {len(host_files)} ficheros cifrados")

    for path, host, rel in host_files:
        actual = file_recipients(path)
        if not actual:
            errors.append(f"{rel}: no tiene metadata sops.age[].recipient (¿está cifrado?)")
            continue
        per_host.setdefault(host, set()).update(actual)
        recipient_sets.append(actual)

        matching = next((rule for rule in rules if rule[0].search(rel)), None)
        if matching is None:
            errors.append(f"{rel}: ninguna creation_rule de .sops.yaml casa con esta ruta")
            print(f"  FALLO {rel}: sin regla")
            continue
        _, expected, regex = matching
        if actual != expected:
            extra = actual - expected
            missing = expected - actual
            detail = []
            if extra:
                detail.append(f"sobran {set_of(extra)}")
            if missing:
                detail.append(f"faltan {set_of(missing)}")
            errors.append(
                f"{rel}: recipients del fichero {set_of(actual)} != regla /{regex}/ "
                f"{set_of(expected)} ({'; '.join(detail)})"
            )
            print(f"  FALLO {rel}: no coincide con /{regex}/")
        else:
            print(f"  OK    {rel}: {set_of(actual)}")

    common = set.intersection(*recipient_sets) if recipient_sets else set()
    if not common:
        errors.append(
            "no hay ningún recipient común a TODOS los ficheros: falta la clave "
            "del operador en alguna regla/fichero (sin ella nadie puede administrar "
            "todos los secretos)"
        )
    else:
        print(f"  operador (común): {set_of(common)}")

    hosts = sorted(per_host)
    if len(hosts) < 2:
        print(f"AVISO: solo hay {len(hosts)} host(s) con secretos; el aislamiento entre hosts no es comprobable")
    for host in hosts:
        others = set().union(*(per_host[h] for h in hosts if h != host))
        exclusive = per_host[host] - others
        if not exclusive:
            errors.append(
                f"{host}: no tiene ningún recipient exclusivo; comparte todos "
                f"({set_of(per_host[host])}) con otros hosts"
            )
        else:
            print(f"  aislamiento {host}: exclusivo(s) {set_of(exclusive)}")

    if errors:
        print(f"{len(errors)} error(es):", file=sys.stderr)
        for error in errors:
            print(f" - {error}", file=sys.stderr)
        return 1
    print(f"OK: {len(host_files)} ficheros de {len(hosts)} host(s) con recipients exactos y aislados")
    return 0


if __name__ == "__main__":
    sys.exit(main())