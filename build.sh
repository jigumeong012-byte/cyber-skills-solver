#!/usr/bin/env bash
# Package the plugin as dist/cyber-skills-solver.plugin
set -Eeuo pipefail
cd "$(dirname "$0")"
mkdir -p dist
rm -f dist/cyber-skills-solver.plugin
zip -qr dist/cyber-skills-solver.plugin .claude-plugin agents skills README.md LICENSE
echo "built dist/cyber-skills-solver.plugin"
