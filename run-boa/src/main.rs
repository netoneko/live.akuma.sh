// SPDX-License-Identifier: BSD-3-Clause
// Copyright (c) 2026, Kirill Maksimov
// AI-generated (Claude Opus 5.5, Anthropic).
//
// STAGE(akuma): runs the Akuma kernel (akuma.wasm) on Boa + boa_webassembly with the page's own host.js, as
// public/run-node.mjs does under Node. It is the first milestone of the Servo-on-Boa browser: the same kernel boot,
// with no browser and no Node.
//
//   run-boa [--site DIR] [--trace] [--verbose] [--jit] [--stats] [--shell] --sh 'uname -a'
//   run-boa [--site DIR] ELF [ARG...]
//
// --shell runs an interactive login shell on this terminal (put the terminal in raw mode yourself: `stty raw -echo`).
use std::{
    cell::Cell,
    io::{Read, Write},
    path::{Path, PathBuf},
    rc::Rc,
    time::Instant,
};

use boa_engine::{
    Context, JsArgs, JsNativeError, JsResult, JsValue, NativeFunction, Source, js_string,
    builtins::promise::PromiseState,
    module::{Module, SimpleModuleLoader},
    object::{
        ObjectInitializer,
        builtins::{AlignedVec, JsArray, JsArrayBuffer},
    },
    property::Attribute,
};

const RUNNER: &str = r#"
import { run } from "./host.js";
const r = globalThis.__runner;
const t0 = performance.now();
if (r.stats) {
  // --stats: time the compile, and count each export's calls and the time spent inside it.
  const stats = (globalThis.__stats = { compileMs: 0, calls: {} });
  const instantiate = WebAssembly.instantiate;
  WebAssembly.instantiate = async (...a) => {
    const t = performance.now();
    const { module, instance } = await instantiate(...a);
    stats.compileMs = performance.now() - t;
    const exports = {};
    for (const [k, v] of Object.entries(instance.exports)) {
      if (typeof v !== "function") { exports[k] = v; continue; }
      const c = (stats.calls[k] = { n: 0, ms: 0 });
      exports[k] = (...args) => { const t = performance.now(); try { return v(...args); } finally { c.n++; c.ms += performance.now() - t; } };
    }
    return { module, instance: { exports } };
  };
}
let tty = null;
if (r.shell) {
  tty = {
    rows: 24, cols: 80,
    attach(term) {
      const poll = () => { const keys = r.readStdin(); if (keys) term.input(new Uint8Array(keys)); setTimeout(poll, 20); };
      poll();
    },
  };
}
const status = await run({
  wasm: r.readFile("akuma.wasm"),
  elf: new Uint8Array(r.readFile(r.elf)),
  rootfs: new Uint8Array(r.readFile("rootfs.tar")),
  argv: r.argv,
  trace: r.trace,
  quiet: !r.verbose,
  jit: r.jit,
  net: null,
  tty,
  envp: ["HOME=/root", "PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin", "TERM=xterm-256color"],
  write: (fd, text) => r.write(fd, text),
});
if (r.stats) {
  const s = globalThis.__stats;
  r.write(2, `[run-boa] total ${(performance.now() - t0).toFixed(0)} ms, compile ${s.compileMs.toFixed(0)} ms\n`);
  for (const [k, c] of Object.entries(s.calls)) if (c.n) r.write(2, `[run-boa]   ${k}: ${c.n} calls, ${c.ms.toFixed(0)} ms\n`);
}
r.exit(typeof status === "number" ? status & 255 : 1);
"#;

thread_local! {
    static EXIT: Cell<Option<i32>> = const { Cell::new(None) };
}

fn main() {
    let mut site = PathBuf::from("public");
    let (mut trace, mut verbose, mut jit, mut shell, mut stats, mut sh) = (false, false, false, false, false, None);
    let mut pos = Vec::new();
    let mut args = std::env::args().skip(1);
    while let Some(a) = args.next() {
        match a.as_str() {
            "--site" => site = args.next().expect("--site DIR").into(),
            "--trace" => trace = true,
            "--verbose" => verbose = true,
            "--jit" => jit = true,
            "--shell" => shell = true,
            "--stats" => stats = true,
            "--sh" => sh = Some(args.next().expect("--sh CMD")),
            _ => pos.push(a),
        }
    }
    let (elf, argv): (String, Vec<String>) = if let Some(c) = sh {
        ("busybox.elf".into(), vec!["/bin/busybox".into(), "sh".into(), "-c".into(), c])
    } else if shell {
        ("busybox.elf".into(), vec!["-sh".into()])
    } else {
        let name = if pos.is_empty() { "nettest.elf".to_owned() } else { pos.remove(0) };
        (name.clone(), std::iter::once(name).chain(pos).collect())
    };
    let site = site.canonicalize().expect("the site directory");
    match boot(&site, &elf, &argv, [trace, verbose, jit, shell, stats]) {
        Ok(()) => std::process::exit(EXIT.get().unwrap_or(1)),
        Err(e) => {
            eprintln!("run-boa: {e}");
            std::process::exit(1);
        }
    }
}

fn boot(site: &Path, elf: &str, argv: &[String], flags: [bool; 5]) -> JsResult<()> {
    let [trace, verbose, jit, shell, stats] = flags;
    let loader = Rc::new(SimpleModuleLoader::new(site)?);
    let context = &mut Context::builder().module_loader(loader).build()?;
    boa_runtime::register(boa_runtime::extensions::ConsoleExtension::default(), None, context)?;
    // wasmtime's baseline compiler, Winch, by default: it compiles akuma.wasm ~4x faster than Cranelift, which is
    // most of the boot. BOA_WASM=cranelift|pulley picks the optimizing compiler or the interpreter instead.
    let mut config = boa_webassembly::default_config();
    match std::env::var("BOA_WASM").as_deref() {
        Ok("cranelift") => {}
        #[cfg(feature = "winch")]
        Ok("winch") | Err(_) => drop(config.strategy(wasmtime::Strategy::Winch)),
        #[cfg(feature = "pulley")]
        Ok("pulley") => drop(config.target("pulley64").map_err(|e| JsNativeError::error().with_message(e.to_string()))?),
        _ => {}
    }
    let engine = boa_webassembly::Engine::new(&config).map_err(|e| JsNativeError::error().with_message(e.to_string()))?;
    boa_webassembly::register_with_engine(engine, context)?;

    // performance.now(): the page's clock (Boa's runtime has no `performance`).
    let start = Instant::now();
    let now = NativeFunction::from_copy_closure_with_captures(
        |_, _, start: &Started, _| Ok(JsValue::from(start.0.elapsed().as_secs_f64() * 1000.0)),
        Started(start),
    );
    let performance = ObjectInitializer::new(context).function(now, js_string!("now"), 0).build();
    context.register_global_property(js_string!("performance"), performance, Attribute::all())?;

    let site_dir = js_string!(site.to_string_lossy().as_ref());
    let argv_js = JsArray::from_iter(argv.iter().map(|a| JsValue::from(js_string!(a.as_str()))), context);
    let runner = ObjectInitializer::new(context)
        .function(NativeFunction::from_copy_closure(read_file), js_string!("readFile"), 1)
        .function(NativeFunction::from_copy_closure(write), js_string!("write"), 2)
        .function(NativeFunction::from_copy_closure(exit), js_string!("exit"), 1)
        .function(NativeFunction::from_copy_closure(read_stdin), js_string!("readStdin"), 0)
        .property(js_string!("site"), site_dir, Attribute::all())
        .property(js_string!("elf"), js_string!(elf), Attribute::all())
        .property(js_string!("argv"), argv_js, Attribute::all())
        .property(js_string!("trace"), trace, Attribute::all())
        .property(js_string!("verbose"), verbose, Attribute::all())
        .property(js_string!("jit"), jit, Attribute::all())
        .property(js_string!("shell"), shell, Attribute::all())
        .property(js_string!("stats"), stats, Attribute::all())
        .build();
    context.register_global_property(js_string!("__runner"), runner, Attribute::all())?;
    if shell {
        set_stdin_nonblocking();
    }

    let path = site.join("run-boa.mjs");
    let source = Source::from_bytes(RUNNER).with_path(&path);
    let module = Module::parse(source, None, context)?;
    let promise = module.load_link_evaluate(context);
    context.run_jobs()?;
    match promise.state() {
        PromiseState::Fulfilled(_) => Ok(()),
        PromiseState::Rejected(e) => Err(boa_engine::JsError::from_opaque(e)),
        PromiseState::Pending => Err(JsNativeError::error().with_message("the runner never finished").into()),
    }
}

#[derive(Clone, boa_gc::Trace, boa_gc::Finalize)]
struct Started(#[unsafe_ignore_trace] Instant);

fn site_path(context: &mut Context, name: &str) -> JsResult<PathBuf> {
    let r = context.global_object().get(js_string!("__runner"), context)?;
    let site = r.as_object().expect("runner").get(js_string!("site"), context)?;
    Ok(Path::new(&site.to_string(context)?.to_std_string_lossy()).join(name))
}

fn read_file(_: &JsValue, args: &[JsValue], context: &mut Context) -> JsResult<JsValue> {
    let name = args.get_or_undefined(0).to_string(context)?.to_std_string_lossy();
    let path = site_path(context, &name)?;
    let bytes = std::fs::read(&path)
        .map_err(|e| JsNativeError::error().with_message(format!("{}: {e}", path.display())))?;
    Ok(JsArrayBuffer::from_byte_block(AlignedVec::from_slice(64, &bytes), context)?.into())
}

fn write(_: &JsValue, args: &[JsValue], context: &mut Context) -> JsResult<JsValue> {
    let fd = args.get_or_undefined(0).to_i32(context)?;
    let text = args.get_or_undefined(1).to_string(context)?.to_std_string_lossy();
    if fd == 2 {
        let _ = std::io::stderr().write_all(text.as_bytes());
    } else {
        let mut out = std::io::stdout();
        let _ = out.write_all(text.as_bytes());
        let _ = out.flush();
    }
    Ok(JsValue::undefined())
}

fn exit(_: &JsValue, args: &[JsValue], context: &mut Context) -> JsResult<JsValue> {
    EXIT.set(Some(args.get_or_undefined(0).to_i32(context)?));
    Ok(JsValue::undefined())
}

/// What is waiting on stdin (non-blocking), as an ArrayBuffer, or null.
fn read_stdin(_: &JsValue, _: &[JsValue], context: &mut Context) -> JsResult<JsValue> {
    let mut buf = [0u8; 4096];
    match std::io::stdin().read(&mut buf) {
        Ok(n) if n > 0 => Ok(JsArrayBuffer::from_byte_block(AlignedVec::from_slice(64, &buf[..n]), context)?.into()),
        _ => Ok(JsValue::null()),
    }
}

fn set_stdin_nonblocking() {
    // F_GETFL = 3, F_SETFL = 4, O_NONBLOCK = 0o4000 on Linux (and on Akuma, which follows it).
    unsafe extern "C" {
        fn fcntl(fd: i32, cmd: i32, ...) -> i32;
    }
    // SAFETY: fcntl on fd 0 with integer arguments.
    unsafe {
        let flags = fcntl(0, 3);
        if flags >= 0 {
            fcntl(0, 4, flags | 0o4000);
        }
    }
}
