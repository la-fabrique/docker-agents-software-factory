#!/usr/bin/env python3
"""Copy the shared skills of /skills into each agent that uses them.

    scripts/sync-skills.py          update agents/<name>/.agents/skills
    scripts/sync-skills.py --check  change nothing, fail if a copy is not up to date

The skills of an agent are the names listed in agents/<name>/<name>.yaml. Needs PyYAML.
"""

import shutil
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "skills"


def skill_names(config_file):
    """Return the skill names listed in an agent file."""
    config = yaml.safe_load(config_file.read_text(encoding="utf-8"))
    lists = list((config.get("skills") or {}).values())
    lists += [agent.get("skills") or [] for agent in config["agents"].values()]
    names = set()
    for items in lists:
        if not isinstance(items, list):
            sys.exit(f"{config_file}: list the skills by name, do not use `skills: true`")
        for item in items:
            if isinstance(item, dict) or item == "local":  # inline skill, or the local source
                continue
            if item.startswith(("http://", "https://")):
                sys.exit(f"{config_file}: remote skill source not allowed: {item}")
            if not (SOURCE / item / "SKILL.md").is_file():
                sys.exit(f"{config_file}: skill not found: skills/{item}/SKILL.md")
            names.add(item)
    return names


def snapshot(folder):
    """Map each file of a folder to its content and executable bit. A symlink never matches a real file."""
    if folder.is_symlink():
        return {".": "symlink"}
    return {
        path.relative_to(folder).as_posix(): "symlink"
        if path.is_symlink()
        else (path.read_bytes(), path.stat().st_mode & 0o100)
        for path in folder.rglob("*")
        if path.is_symlink() or path.is_file()
    }


def main():
    if sys.argv[1:] not in ([], ["--check"]):
        sys.exit(__doc__)
    check = bool(sys.argv[1:])

    for path in SOURCE.rglob("*"):
        if path.is_symlink():
            sys.exit(f"{path}: symlinks are not allowed in skills")

    outdated = False
    for agent in sorted(path for path in (ROOT / "agents").iterdir() if path.is_dir()):
        config_file = agent / f"{agent.name}.yaml"
        if not config_file.is_file():
            sys.exit(f"{config_file}: file not found")
        target = agent / ".agents" / "skills"
        expected = {
            f"{name}/{path}": content
            for name in skill_names(config_file)
            for path, content in snapshot(SOURCE / name).items()
        }
        actual = snapshot(target)
        changed = sorted(p for p in expected.keys() | actual.keys() if expected.get(p) != actual.get(p))
        if not changed:
            continue
        outdated = True
        for path in changed:
            print(f"{'outdated' if check else 'updated'}: {(target / path).relative_to(ROOT)}")
        if check:
            continue
        if target.is_symlink():
            target.unlink()
        elif target.exists():
            shutil.rmtree(target)
        for name in {path.split("/")[0] for path in expected}:
            shutil.copytree(SOURCE / name, target / name)

    if check and outdated:
        sys.exit("Edit skills/ only, then run scripts/sync-skills.py and commit the result.")


if __name__ == "__main__":
    main()
