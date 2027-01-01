// dsh-app ESM resolution cache for `dsh web` (reached through local-web -> boot-cache).
//
// Under proot every resolver step (the node_modules ancestor walk and package.json probes)
// traps into the tracer. DSH boots one fixed, hoisted module tree from /opt/dsh: a bare
// specifier resolved from any of its files yields the same URL, and a relative specifier
// yields the same URL for every file in the same directory. This preload remembers Node's
// own resolution results, so a second boot skips most of those syscalls. Misses always fall
// through to Node's resolver and are recorded for the next boot.
//
// Only results inside /opt/dsh or /opt/dsh-go are persisted, keyed by the runtime identity,
// under $DSH_HOME/.cache/dsh-boot-resolve.json. If that file is stale, unreadable, or
// anything here fails, DSH boots normally.
import fs from 'node:fs';
import { registerHooks } from 'node:module';
import { isMainThread } from 'node:worker_threads';
import { join } from 'node:path';

export const VERSION = 2;
export const RUNTIME_ROOTS = ['/opt/dsh/', '/opt/dsh-go/'];
const RUNTIME_ROOT = RUNTIME_ROOTS[0];
const NODE_MODULES = RUNTIME_ROOT + 'node_modules/';
const CACHE_NAME = 'dsh-boot-resolve.json';

function isFileUrlResult(result) {
  return result !== null && typeof result === 'object' && typeof result.url === 'string' &&
    result.url.startsWith('file:');
}
function runtimeUrl(url) {
  return RUNTIME_ROOTS.some((root) => url.startsWith('file://' + root));
}
function schemeSpecifier(specifier) {
  return /^[a-zA-Z][a-zA-Z0-9+.-]*:/.test(specifier);
}
function bareSpecifier(specifier) {
  return specifier.length > 0 && specifier[0] !== '.' && specifier[0] !== '/' &&
    specifier[0] !== '#' && !schemeSpecifier(specifier);
}
function conditionKey(context) {
  return (context.conditions || []).join(',') + '\u0000' + JSON.stringify(context.importAttributes || {});
}
function dirOf(parentURL) {
  try { return new URL('.', parentURL).href; } catch { return null; }
}
// The top-level package directory holding `path`, or null when `path` is below a nested
// node_modules (the parent then resolves bare specifiers against that nested tree).
function packageDirOf(path) {
  if (!path.startsWith(NODE_MODULES)) return null;
  const parts = path.slice(NODE_MODULES.length).split('/');
  const count = parts[0].startsWith('@') ? 2 : 1;
  if (parts.length <= count) return null;
  if (parts.slice(count).includes('node_modules')) return null;
  return NODE_MODULES + parts.slice(0, count).join('/');
}

function runtimeIdentity(fsImpl) {
  const texts = [`v${VERSION}`, process.version];
  try {
    const runtime = JSON.parse(fsImpl.readFileSync('/etc/dsh-app/runtime.json', 'utf8'));
    const stable = {};
    for (const key of ['abi', 'dshVersion', 'nodeVersion', 'pnpmVersion', 'prootVersion',
      'ubuntuVersion', 'dshGoBridge']) {
      if (runtime[key] !== undefined) stable[key] = runtime[key];
    }
    if (Array.isArray(runtime.dshPatches)) stable.dshPatches = runtime.dshPatches;
    texts.push(JSON.stringify(stable));
  } catch { texts.push('-'); }
  for (const p of [RUNTIME_ROOT + 'node_modules/@deepseek-ai/dsh/package.json',
    RUNTIME_ROOTS[1] + 'boot-resolve.mjs']) {
    try { texts.push(fsImpl.readFileSync(p, 'utf8')); } catch { texts.push('-'); }
  }
  return texts.join('\n\u0000\n');
}
function readCache(fsImpl, file, identity) {
  try {
    const data = JSON.parse(fsImpl.readFileSync(file, 'utf8'));
    if (data && data.version === VERSION && data.fingerprint === identity) return data;
  } catch {}
  return void 0;
}
function runtimeDir(dir) {
  return dir.startsWith('file://' + RUNTIME_ROOT) || dir.startsWith('file://' + RUNTIME_ROOTS[1]);
}

/**
 * Install the resolution cache. Returns the hook handle and a save function; failures in the
 * cache itself never affect resolution (each cache access is guarded and misses fall through).
 */
export function installResolveCache({ fsImpl = fs, register = registerHooks,
  home = process.env.DSH_HOME || '/root/.dsh' } = {}) {
  const cacheDir = join(home, '.cache');
  const cachePath = join(cacheDir, CACHE_NAME);
  const identity = runtimeIdentity(fsImpl);
  const byBare = new Map(); // "<specifier>\0<conditions>" -> [url, format?]
  const byDir = new Map();  // "<specifier>\0<parent dir URL>\0<conditions>" -> [url, format?]
  for (const file of [RUNTIME_ROOTS[1] + 'seed/' + CACHE_NAME, cachePath]) {
    const loaded = readCache(fsImpl, file, identity);
    if (loaded === void 0) continue;
    for (const [key, value] of loaded.bare || []) byBare.set(key, value);
    for (const [key, value] of loaded.dir || []) byDir.set(key, value);
  }
  let dirty = false;
  let saveTimer;
  function save() {
    if (!dirty) return;
    dirty = false;
    try {
      fsImpl.mkdirSync(cacheDir, { recursive: true });
      const tmp = cachePath + '.tmp';
      fsImpl.writeFileSync(tmp, JSON.stringify({ version: VERSION, fingerprint: identity,
        bare: [...byBare], dir: [...byDir] }));
      fsImpl.renameSync(tmp, cachePath);
    } catch {}
  }
  function scheduleSave() {
    dirty = true;
    if (saveTimer) return;
    saveTimer = setTimeout(() => { saveTimer = undefined; save(); }, 2000);
    saveTimer.unref?.();
  }
  function reply(value) {
    return value.length > 1 ? { url: value[0], format: value[1], shortCircuit: true }
      : { url: value[0], shortCircuit: true };
  }
  function remember(map, key, result, persist) {
    if (!persist || !isFileUrlResult(result) || !runtimeUrl(result.url)) return;
    map.set(key, result.format === undefined ? [result.url] : [result.url, result.format]);
    scheduleSave();
  }
  // A package that carries its own node_modules may resolve a bare specifier differently
  // from the hoisted tree; those parents only use the per-directory cache.
  const nested = new Map();
  function hasNested(pkg) {
    let value = nested.get(pkg);
    if (value === undefined) {
      try { value = fsImpl.existsSync(pkg + '/node_modules'); } catch { value = true; }
      nested.set(pkg, value);
    }
    return value;
  }
  function globalBareAllowed(parentPath) {
    const pkg = packageDirOf(parentPath);
    if (pkg === null) return !parentPath.startsWith(NODE_MODULES);
    return !hasNested(pkg);
  }
  let handle;
  try {
    handle = register({
      resolve(specifier, context, nextResolve) {
        if (typeof specifier !== 'string' || specifier.length === 0) return nextResolve(specifier, context);
        const parentURL = context.parentURL;
        if (typeof parentURL !== 'string' || !parentURL.startsWith('file:')) return nextResolve(specifier, context);
        if (schemeSpecifier(specifier)) return nextResolve(specifier, context);
        const conditions = conditionKey(context);
        if (bareSpecifier(specifier)) {
          const parentPath = parentURL.slice('file://'.length);
          if (parentURL.startsWith('file://' + RUNTIME_ROOT) && globalBareAllowed(parentPath)) {
            const key = specifier + '\u0000' + conditions;
            const hit = byBare.get(key);
            if (hit !== undefined) return reply(hit);
            const result = nextResolve(specifier, context);
            remember(byBare, key, result, true);
            return result;
          }
        }
        const dir = dirOf(parentURL);
        if (dir === null) return nextResolve(specifier, context);
        const key = specifier + '\u0000' + dir + '\u0000' + conditions;
        const hit = byDir.get(key);
        if (hit !== undefined) return reply(hit);
        const result = nextResolve(specifier, context);
        remember(byDir, key, result, runtimeDir(dir));
        return result;
      },
    });
  } catch {
    return { save() {}, uninstall() {} };
  }
  const interval = setInterval(save, 3000);
  interval.unref?.();
  const uninstall = () => {
    clearInterval(interval);
    if (saveTimer) clearTimeout(saveTimer);
    save();
    try { handle?.deregister?.(); } catch {}
  };
  process.on('exit', save);
  return { save, uninstall };
}

// Preloaded by boot-cache for the shim's `dsh web` only; inert anywhere else (workers, other
// commands, tests, direct launch where the ptrace-free launch needs no path cache).
const directRoot = globalThis[Symbol.for('dsh.go.direct')]?.root;
if (isMainThread && process.argv[2] === 'web' && process.env.DSH_GO_BOOT_CACHE !== '0' && !directRoot) {
  try { installResolveCache(); } catch {
    // Never in the way of the launch: without the cache DSH just resolves every import.
  }
}
