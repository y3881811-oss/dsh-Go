// dsh-app start-up metadata cache for `dsh web` (reached through local-web -> boot-cache).
//
// While DSH boots it reads display metadata for every plugin (locale JSON + package.json +
// icon via dsh-app-boot's readPluginMeta), parses the same YAML configuration layers several
// times (parseEntryYaml), and walks the installation dependency tree
// (collectInstallationScopePackages). Those are pure functions of the read-only runtime tree,
// yet they cost seconds under proot.
//
// This preload wraps those functions in dsh-app-boot's built module (only exact function
// declarations are rewritten; if the engine changes shape, the rewrite is skipped and boot
// continues normally) and memoizes their results:
// - plugin metadata is keyed by specifier + parent URL and invalidated by the runtime identity;
//   only runtime-owned packages are persisted, so local profile plugins stay uncached;
// - installation scope is keyed by its anchor and skipped bundles;
// - YAML parse results are content-addressed, so an edited file always parses afresh.
// The store lives under $DSH_HOME/.cache/dsh-plugin-cache.json. A runtime can also ship a
// precomputed seed under /opt/dsh-go/seed/dsh-plugin-cache.json: a fresh install loads it on
// the first boot, so the cache does not have to be built by a slow first run.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { registerHooks } from 'node:module';
import { isMainThread } from 'node:worker_threads';

export const VERSION = 2;
const HOME = process.env.DSH_HOME || '/root/.dsh';
const CACHE_DIR = path.join(HOME, '.cache');
const CACHE_FILE = path.join(CACHE_DIR, 'dsh-plugin-cache.json');
const SEED_FILE = '/opt/dsh-go/seed/dsh-plugin-cache.json';
const TARGET_URL = 'file:///opt/dsh/node_modules/@deepseek-ai/dsh-app-boot/lib/index.js';
const UNDEFINED = { __dshUndefined: true };
const RUNTIME_ROOTS = ['file:///opt/dsh/', 'file:///opt/dsh-go/'];

function readText(p) {
  try { return fs.readFileSync(p, 'utf8'); } catch { return '-'; }
}
function runtimeIdentity() {
  try {
    const runtime = JSON.parse(readText('/etc/dsh-app/runtime.json'));
    const stable = {};
    for (const key of ['abi', 'dshVersion', 'nodeVersion', 'pnpmVersion', 'prootVersion',
      'ubuntuVersion', 'dshGoBridge']) {
      if (runtime[key] !== undefined) stable[key] = runtime[key];
    }
    if (Array.isArray(runtime.dshPatches)) stable.dshPatches = runtime.dshPatches;
    return JSON.stringify(stable);
  } catch { return readText('/etc/dsh-app/runtime.json'); }
}
function identity() {
  return [`v${VERSION}`, process.version, runtimeIdentity(),
    readText('/opt/dsh/node_modules/@deepseek-ai/dsh/package.json'),
    readText('/opt/dsh-go/boot-metadata.mjs')].join('\n\u0000\n');
}
function runtimeParent(parent) {
  return typeof parent === 'string' && RUNTIME_ROOTS.some((root) => parent.startsWith(root));
}
function cacheableMetaKey(key) {
  const sep = key.indexOf('\u0000');
  const specifier = sep < 0 ? key : key.slice(0, sep);
  const parent = sep < 0 ? '' : key.slice(sep + 1);
  // Engine packages may be read from the profile root (their parent URL is the profile
  // manifest/patch), so classify them by their @deepseek-ai package name as well.
  return specifier.startsWith('@deepseek-ai/') || runtimeParent(parent);
}

export function installMetadataCache() {
  const id = identity();
  const meta = new Map();
  const yaml = new Map();
  const scope = new Map();
  let loaded = false;
  let dirty = false;
  let saveTimer;
  function load() {
    if (loaded) return;
    loaded = true;
    const merge = (file, prefer) => {
      let data;
      try { data = JSON.parse(readText(file)); } catch { return; }
      if (!data || data.version !== VERSION) return;
      for (const [key, value] of data.yaml || []) if (prefer || !yaml.has(key)) yaml.set(key, value);
      if (data.identity !== id) return;
      for (const [key, value] of data.meta || []) if (prefer || !meta.has(key)) meta.set(key, value);
      for (const [key, value] of data.scope || []) if (prefer || !scope.has(key)) scope.set(key, value);
    };
    merge(SEED_FILE, false);
    merge(CACHE_FILE, true);
  }
  function save() {
    if (!dirty) return;
    dirty = false;
    try {
      fs.mkdirSync(CACHE_DIR, { recursive: true });
      load();
      const tmp = CACHE_FILE + '.tmp';
      fs.writeFileSync(tmp, JSON.stringify({ version: VERSION, identity: id,
        meta: [...meta], yaml: [...yaml], scope: [...scope] }));
      fs.renameSync(tmp, CACHE_FILE);
    } catch {}
  }
  function scheduleSave() {
    dirty = true;
    if (saveTimer) return;
    saveTimer = setTimeout(() => { saveTimer = undefined; save(); }, 2000);
    saveTimer.unref?.();
  }
  const decode = (value) => value && value.__dshUndefined === true ? undefined : value;
  globalThis[Symbol.for('dsh.go.pluginMeta')] = (specifier, parentURL, compute) => {
    load();
    const key = specifier + '\u0000' + String(parentURL);
    if (meta.has(key)) return decode(meta.get(key));
    const value = compute(specifier, parentURL);
    if (cacheableMetaKey(key)) {
      meta.set(key, value === undefined ? UNDEFINED : value);
      scheduleSave();
    }
    return value;
  };
  globalThis[Symbol.for('dsh.go.parseEntryYaml')] = (content, compute) => {
    load();
    const key = crypto.createHash('sha1').update(content).digest('hex');
    if (yaml.has(key)) return decode(yaml.get(key));
    const value = compute(content);
    yaml.set(key, value === undefined ? UNDEFINED : value);
    scheduleSave();
    return value;
  };
  globalThis[Symbol.for('dsh.go.installScope')] = (installAnchor, skippedBundles, compute) => {
    load();
    const key = String(installAnchor) + '\u0000' +
      [...skippedBundles].map(String).sort().join('\u0000');
    let rows = scope.get(key);
    if (rows === undefined) {
      const value = compute(installAnchor, skippedBundles);
      rows = {
        names: [...value.packageNames],
        dirs: [...value.packageDirs],
        declarers: [...value.declarers],
        versions: [...value.versions],
      };
      scope.set(key, rows);
      scheduleSave();
    }
    return {
      packageNames: new Set(rows.names || []),
      packageDirs: new Map(rows.dirs || []),
      declarers: new Map(rows.declarers || []),
      versions: new Map((rows.versions || []).map(([name, version]) =>
        [name, version === null ? undefined : version])),
    };
  };
  const interval = setInterval(save, 3000);
  interval.unref?.();
  process.on('exit', save);
  let handle;
  try {
    handle = registerHooks({
      load(url, context, nextLoad) {
        const result = nextLoad(url, context);
        if (url !== TARGET_URL) return result;
        try {
          const source = typeof result.source === 'string' ? result.source
            : Buffer.from(result.source).toString('utf8');
          let modified = source;
          const replace = (marker, wrappers) => {
            const at = modified.indexOf(marker);
            if (at === -1 || modified.indexOf(marker, at + marker.length) !== -1) return;
            const replacement = marker + wrappers;
            modified = modified.slice(0, at) + replacement + modified.slice(at + marker.length);
          };
          replace('function readPluginMeta(specifier, parentURL) {',
            '\n\tconst __metaCache = globalThis[Symbol.for("dsh.go.pluginMeta")];' +
            '\n\tif (__metaCache !== void 0) return __metaCache(specifier, parentURL, readPluginMetaUncached);' +
            '\n\treturn readPluginMetaUncached(specifier, parentURL);\n}' +
            '\nfunction readPluginMetaUncached(specifier, parentURL) {');
          replace('function parseEntryYaml(content) {',
            '\n\tconst __yamlCache = globalThis[Symbol.for("dsh.go.parseEntryYaml")];' +
            '\n\tif (__yamlCache !== void 0) return __yamlCache(content, parseEntryYamlUncached);' +
            '\n\treturn parseEntryYamlUncached(content);\n}' +
            '\nfunction parseEntryYamlUncached(content) {');
          replace('function collectInstallationScopePackages(installAnchor, skippedBundles) {',
            '\n\tconst __scopeCache = globalThis[Symbol.for("dsh.go.installScope")];' +
            '\n\tif (__scopeCache !== void 0) return __scopeCache(installAnchor, skippedBundles, collectInstallationScopePackagesUncached);' +
            '\n\treturn collectInstallationScopePackagesUncached(installAnchor, skippedBundles);\n}' +
            '\nfunction collectInstallationScopePackagesUncached(installAnchor, skippedBundles) {');
          if (modified !== source) return { ...result, source: modified };
        } catch {}
        return result;
      },
    });
  } catch {
    // Without the rewrite DSH still boots; it just reads the metadata and scope again.
  }
  return {
    save,
    uninstall() {
      clearInterval(interval);
      if (saveTimer) clearTimeout(saveTimer);
      save();
      try { handle?.deregister?.(); } catch {}
    },
  };
}

// Preloaded by boot-cache for the shim's `dsh web` only; inert anywhere else (workers, other
// commands, tests, direct launch where the ptrace-free launch needs no cache).
const directRoot = globalThis[Symbol.for('dsh.go.direct')]?.root;
if (isMainThread && process.argv[2] === 'web' && process.env.DSH_GO_BOOT_CACHE !== '0' && !directRoot) {
  try { installMetadataCache(); } catch {}
}
