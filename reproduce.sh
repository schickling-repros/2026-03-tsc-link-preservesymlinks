#!/usr/bin/env bash
set -euo pipefail

echo "=== Prerequisites: pnpm 11 ==="
pnpm --version

echo ""
echo "=== Step 1: Install library (nested repo) deps ==="
cd repos/library
pnpm install
cd ../..

echo ""
echo "=== Step 2: Install consumer (root workspace) deps ==="
pnpm install

echo ""
echo "=== Step 3: Show TypeScript version ==="
pnpm exec tsc --version

echo ""
echo "=== Step 4: Verify per-package node_modules/effect (the root cause) ==="
echo "Root effect:"
ls -la node_modules/effect
echo ""
echo "App per-package effect (should NOT exist with hoisting, but does due to link:):"
ls -la packages/app/node_modules/effect
echo ""
echo "Library per-package effect:"
ls -la repos/library/packages/utils/node_modules/effect

echo ""
echo "=== Step 5: Run tsc --build (expect TS2742 error) ==="
echo ""
if pnpm exec tsc --build tsconfig.json 2>&1; then
  echo "ERROR: tsc succeeded unexpectedly. Bug not reproduced."
  exit 1
else
  echo ""
  echo "=== Bug reproduced! ==="
  echo "TS2742: The inferred type cannot be named without a reference to a per-package effect path."
  echo "This happens because preserveSymlinks:true makes tsc treat symlinks to the same package"
  echo "as distinct modules when they resolve through different node_modules paths."
fi
