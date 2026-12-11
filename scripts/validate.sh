#!/usr/bin/env bash
# Validate the skill repository before publishing.
#
# Generic checks run everywhere (local and CI). If an untracked
# .forbidden-terms.local file exists, its terms are also checked. That file is
# gitignored, so private project names never enter the public repository.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

python3 - <<'PY'
import json
import os
import re
import sys

ROOT = os.getcwd()
errors = []


def err(message):
    errors.append(message)


def text_files():
    skip_dirs = {".git", "node_modules"}
    skip_files = {"scripts/validate.sh", ".forbidden-terms.local"}
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in skip_dirs]
        for name in files:
            path = os.path.relpath(os.path.join(base, name), ROOT)
            if path in skip_files:
                continue
            try:
                with open(path, encoding="utf-8") as handle:
                    yield path, handle.read()
            except (UnicodeDecodeError, OSError):
                continue


# 1. Frontmatter
skill = open("SKILL.md", encoding="utf-8").read()
match = re.match(r"^---\n(.*?)\n---\n", skill, re.S)
if not match:
    err("SKILL.md: frontmatter missing")
else:
    frontmatter = match.group(1)
    name_match = re.search(r"^name:\s*(.+)$", frontmatter, re.M)
    description_match = re.search(r"^description:\s*(.+)$", frontmatter, re.M)
    if not name_match:
        err("SKILL.md: frontmatter has no name")
    elif name_match.group(1).strip() != "Subagent Topology":
        err("SKILL.md: name must be 'Subagent Topology'")
    if not description_match:
        err("SKILL.md: frontmatter has no description")

# 2. Internal links
for path, text in text_files():
    if not path.endswith(".md"):
        continue
    refs = set(re.findall(r"`((?:references|templates|examples)/[^`]+)`", text))
    for ref in sorted(refs):
        if not os.path.exists(ref):
            err(f"{path}: dangling reference {ref}")

# 3. Code fences
for path, text in text_files():
    if path.endswith(".md") and text.count("```") % 2:
        err(f"{path}: unbalanced code fences")

# 4. Private absolute paths and emails
email_re = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")
for path, text in text_files():
    if "/home/" in text:
        err(f"{path}: absolute home path")
    for email in email_re.findall(text):
        err(f"{path}: email address {email}")

# 5. Optional private forbidden terms
terms_file = os.path.join(ROOT, ".forbidden-terms.local")
if os.path.exists(terms_file):
    terms = []
    for line in open(terms_file, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#"):
            terms.append(line.lower())
    for path, text in text_files():
        low = text.lower()
        for term in terms:
            if term in low:
                err(f"{path}: forbidden term {term}")

# 6. JSONC snippets in Markdown
def parse_jsonc(source):
    stripped = "\n".join(
        line for line in source.splitlines() if not line.lstrip().startswith("//")
    )
    stripped = re.sub(r",(\s*[}\]])", r"\1", stripped)
    return json.loads(stripped)


for path, text in text_files():
    if not path.endswith(".md"):
        continue
    for index, block in enumerate(
        re.findall(r"```jsonc\n(.*?)```", text, re.S), 1
    ):
        try:
            parse_jsonc(block)
        except json.JSONDecodeError as exc:
            err(f"{path}: invalid JSONC block {index} ({exc})")

# 7. Required layout
required = [
    "SKILL.md",
    "README.md",
    "LICENSE",
    "CHANGELOG.md",
    "references/project-analysis.md",
    "references/role-derivation.md",
    "references/opencode-v2-facts.md",
    "references/permission-model.md",
    "references/model-selection.md",
    "references/handoff-and-state.md",
    "references/security-checklist.md",
    "references/anti-patterns.md",
    "templates/project-profile.md",
    "templates/orchestration-spec.md",
    "templates/agent-orchestrator.md",
    "templates/agent-subagent.md",
    "templates/project-opencode.md",
    "templates/handoff-report.md",
    "templates/smoke-test.md",
    "examples/README.md",
    "examples/infra-config.md",
    "examples/backend-service.md",
    "examples/serverless-bot.md",
    "examples/local-scripts.md",
]
for path in required:
    if not os.path.exists(path):
        err(f"missing required file: {path}")

# 8. Stale layout
stale = [
    "templates/orchestrator-prompt.md",
    "templates/subagent-prompt.md",
    "templates/permissions.jsonc",
]
for path in stale:
    if os.path.exists(path):
        err(f"stale file present: {path}")

# Report
if errors:
    for item in errors:
        print(f"FAIL: {item}")
    sys.exit(1)

print("OK: frontmatter")
print("OK: internal links")
print("OK: code fences")
print("OK: paths and emails")
if os.path.exists(terms_file):
    print("OK: private forbidden terms")
print("OK: JSONC templates")
print("OK: required layout")
print("OK: no stale files")
PY
