# tsc TS2742 with `link:` protocol + `preserveSymlinks`

Minimal reproduction of a TypeScript compiler bug where `preserveSymlinks: true` combined with pnpm's `link:` protocol causes TS2742 errors due to duplicate module identity.

## Problem

When a pnpm workspace package depends on an external package (outside the workspace) via `link:repos/...`, pnpm creates per-package `node_modules/` symlinks even with `publicHoistPattern: ['*']` and `node-linker=hoisted`. With `preserveSymlinks: true` in tsconfig, tsc treats these different symlink paths as different module identities.

This causes:
- **TS2742**: "The inferred type of 'X' cannot be named without a reference to 'pkg/node_modules/effect/...'"

### Why `preserveSymlinks: true` is needed

In a monorepo with `node-linker=hoisted`, packages are symlinked into a flat `node_modules/`. Without `preserveSymlinks`, tsc resolves through symlinks and sees the real paths, which breaks module resolution because the real paths are inside `.pnpm/` store directories that don't match the expected layout.

## Layout

```
/                              # consumer workspace (pnpm workspace root)
├── packages/app/              # consumer package, depends on @library/utils via link:
├── repos/library/             # nested repo (separate pnpm workspace)
│   └── packages/utils/        # library package, depends on effect
└── node_modules/effect/       # hoisted effect (root)

After pnpm install, effect appears at 3 distinct symlink paths:
  1. node_modules/effect                                    -> .pnpm/effect@X/node_modules/effect
  2. packages/app/node_modules/effect                       -> .pnpm/effect@X/node_modules/effect  (same target)
  3. repos/library/packages/utils/node_modules/effect       -> .pnpm/effect@X/node_modules/effect  (library's .pnpm)

With preserveSymlinks:true, tsc sees paths 1, 2, 3 as DIFFERENT modules.
```

## Reproduce

```bash
git clone https://github.com/schickling-repros/2026-03-tsc-link-preservesymlinks.git
cd 2026-03-tsc-link-preservesymlinks
./reproduce.sh
```

Or manually:

```bash
# Install nested repo deps
cd repos/library && pnpm install && cd ../..

# Install root workspace deps
pnpm install

# Run tsc (expect TS2742)
npx tsc --build tsconfig.json
```

Expected output:
```
packages/app/src/index.ts(6,14): error TS2742: The inferred type of 'result' cannot be named
without a reference to '@library/utils/node_modules/effect/Effect'. This is likely not portable.
A type annotation is necessary.
```

## Versions

- pnpm: 11.0.0-beta.2
- TypeScript: 5.9.3
- effect: 3.21.0

## Related issues

- [pnpm#6089](https://github.com/pnpm/pnpm/issues/6089) - Hoisting doesn't work with link: protocol
- [pnpm#3642](https://github.com/pnpm/pnpm/issues/3642) - link: protocol and node_modules layout
- [TypeScript#47663](https://github.com/microsoft/TypeScript/issues/47663) - preserveSymlinks and module identity
- [overengineeringstudio/effect-utils#391](https://github.com/overengineeringstudio/effect-utils/issues/391)
