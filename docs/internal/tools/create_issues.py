#!/usr/bin/env python3
import json
import subprocess
import sys
from pathlib import Path

REPO = "enerBydev/nixos-config"
HERE = Path(__file__).resolve().parent
DOCS = HERE.parent
BACKLOG = DOCS / "04-planning" / "issue-backlog.json"
MAP_FILE = DOCS / "04-planning" / "issue-number-map.json"


def gh(*args):
    return subprocess.run(["gh", *args], check=True, text=True, capture_output=True).stdout.strip()


def render(issue, deps, pending):
    lines = ["## Contexto", "", issue["context"], "", "## Alcance", ""]
    lines += [f"- {x}" for x in issue["scope"]]
    lines += ["", "## Criterios de aceptación", ""]
    lines += [f"- [ ] {x}" for x in issue["acceptance"]]
    lines += ["", "## Tests / evidencia", ""]
    lines += [f"- [ ] {x}" for x in issue["tests"]]
    lines += ["", "## Dependencias", ""]
    if deps:
        lines.append("Depends on " + ", ".join(f"#{d}" for d in deps))
    if pending:
        lines.append("Pendiente de crear: " + ", ".join(pending))
    if not deps and not pending:
        lines.append("Ninguna.")
    lines += ["", "## Fase", "", issue["phase"], "",
              "---", f"Generado desde {BACKLOG.relative_to(DOCS.parent)}"]
    return "\n".join(lines)


def main():
    apply = "--apply" in sys.argv
    data = json.loads(BACKLOG.read_text())
    mapping = json.loads(MAP_FILE.read_text()) if MAP_FILE.exists() else {}

    if apply:
        for label in data["labels"]:
            gh("label", "create", label["name"], "--color", label["color"],
               "--description", label["description"], "--force", "-R", REPO)
        existing = json.loads(gh("api", f"repos/{REPO}/milestones", "--jq",
                                 "[.[].title]"))
        for milestone in data["milestones"]:
            if milestone not in existing:
                gh("api", f"repos/{REPO}/milestones", "-f", f"title={milestone}")

    for issue in data["issues"]:
        if issue["key"] in mapping:
            print(f"skip {issue['key']}: ya creado como #{mapping[issue['key']]}")
            continue
        deps = [mapping[d] for d in issue["depends_on"] if d in mapping]
        pending = [d for d in issue["depends_on"] if d not in mapping]
        body = render(issue, deps, pending)
        if not apply:
            print(f"{issue['key']}: {issue['title']}")
            print(f"  labels: {', '.join(issue['labels'])}")
            print(f"  milestone: {issue['phase']}")
            print(f"  deps: {', '.join(issue['depends_on']) or '-'}")
            continue
        out = gh("issue", "create", "-R", REPO, "--title", issue["title"],
                 "--body", body, "--label", ",".join(issue["labels"]),
                 "--milestone", issue["phase"])
        number = out.rstrip("/").split("/")[-1]
        mapping[issue["key"]] = number
        MAP_FILE.write_text(json.dumps(mapping, indent=2) + "\n")
        print(f"creado #{number}: {issue['title']}")

    if not apply:
        print(f"\nDry-run: {len(data['issues'])} issues, {len(data['labels'])} labels, {len(data['milestones'])} milestones.")
        print("Usa --apply para crearlos en " + REPO)


if __name__ == "__main__":
    main()
