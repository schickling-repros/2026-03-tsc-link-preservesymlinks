import { myEffect } from "@library/utils"

/** Re-export forces tsc to emit a declaration that references the inferred Effect type.
 * When effect resolves from different node_modules paths (per-package vs hoisted),
 * tsc with preserveSymlinks sees them as distinct modules, causing TS2742. */
export const result = myEffect
