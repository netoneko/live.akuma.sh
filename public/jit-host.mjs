// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Pooya Parsa <pooya@pi0.io>
// Copyright (c) 2026, Kirill Maksimov
//
// Adapted from unkernel's test/kwemu-jit-host.mjs (GPL-2.0-or-later, Pooya Parsa): the same compile / install /
// free logic, for a kernel module that exports its own memory and function table. Kept in its own file so the
// rest of the host (host.mjs) stays BSD-3-Clause.

/** The host half of kwemu's JIT tier (src/emu/jitcore.zig; the same contract as test/kwemu-jit-host.mjs and
 *  js/core/jit.ts): kwemu hands over a wasm module for a hot block of guest code, the host compiles it against the
 *  kernel's memory and table and installs its `f` into the slot kwemu named, keeping what was there for
 *  kw_host_jit_free. Synchronous, as kw_emu.h requires. A module linked without the JIT never calls it. */
export function jitHost({ available = true } = {}) {
  let mem, table, big = true;
  const saved = new Map();
  const stats = { compiles: 0, frees: 0, failures: 0, bytes: 0 };
  const idx = (slot) => (big ? BigInt(slot) : slot);
  let simd = false;
  try {
    // i32x4.splat of 0, dropped: does the engine compile v128?
    simd = WebAssembly.validate(new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0, 1, 4, 1, 96, 0, 0, 3, 2, 1, 0, 10, 10, 1, 8, 0, 65, 0, 253, 17, 26, 11]));
  } catch {}
  return {
    stats,
    imports: {
      // bit 0 available, bit 4 each module gets the table as env.table, bit 5 SIMD.
      kw_host_jit_caps: () => (available && table ? 1 | 16 | (simd ? 32 : 0) : 0),
      kw_host_jit_compile(ptr, len, slot) {
        try {
          const bytes = new Uint8Array(mem.buffer, Number(ptr), Number(len)).slice();
          const inst = new WebAssembly.Instance(new WebAssembly.Module(bytes), { env: { memory: mem, table } });
          if (!saved.has(slot)) saved.set(slot, table.get(idx(slot)));
          table.set(idx(slot), inst.exports.f);
          inst.exports.f(0n, 0n, 0n, 0n); // cpu = 0 returns at once: the engine compiles f now, not on first entry
          stats.compiles++;
          stats.bytes += Number(len);
          return 0;
        } catch (e) {
          if (stats.failures++ < 3) console.warn("[akuma] JIT compile failed:", e?.message ?? e);
          return -1;
        }
      },
      kw_host_jit_free(slot) {
        if (!saved.has(slot)) return;
        table.set(idx(slot), saved.get(slot));
        saved.delete(slot);
        stats.frees++;
      },
    },
    attach(exports) {
      mem = exports.memory;
      table = exports.__indirect_function_table;
      big = typeof table?.length === "bigint";
    },
  };
}
