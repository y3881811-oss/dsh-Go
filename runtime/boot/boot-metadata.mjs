// dsh-app start-up metadata cache for `dsh web` (reached through local-web -> boot-cache).
//
// While DSH boots it reads display metadata for every plugin (locale JSON + package.json +
// icon via dsh-app-boot's readPluginMeta) and parses the same YAML configuration layers
// several times (parseEntryYaml). Both are pure functions of files that do not change while
// this runtime runs, yet they cost seconds under proot.
//
// This preload wraps those two functions in dsh-app-boot's built module (only the exact
// function declaration is rewritten; if the engine changes shape, the rewrite is skipped and
// boot continues normally) and memoizes their results:
// - plugin metadata is keyed by specifier + parent URL and invalidated by the runtime,
//   profile dependency set, and linked-plugin manifests;
// - YAML parse results are content-addressed, so an edited file always parses afresh.
// The store lives under $DSH_HOME/.cache/dsh-plugin-cache.json; any failure falls through.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { registerHooks } from 'node:module';
import { isMainThread } from 'node:worker_threads';

export const VERSION = 1;
const HOME = process.env.DSH_HOME || '/root/.dsh';
const CACHE_DIR = path.join(HOME, '.cache');
const CACHE_FILE = path.join(CACHE_DIR, 'dsh-plugin-cache.json');
const TARGET_URL = 'file:///opt/dsh/node_modules/@deepseek-ai/dsh-app-boot/lib/index.js';
const PROFILE_DIR = path.join(HOME, 'profiles/web');
const UNDEFINED = { __dshUndefined: true };

function readText(p) {
  try { return fs.readFileSync(p, 'utf8'); } catch { return '-'; }
}
function identity() {
  const parts = [`v${VERSION}`, process.version,
    readText('/etc/dsh-app/runtime.json'),
    readText('/opt/dsh/node_modules/@deepseek-ai/dsh/package.json'),
    readText(path.join(PROFILE_DIR, 'package.json')),
    readText(path.join(PROFILE_DIR, 'pnpm-lock.yaml')),
    readText('/opt/dsh-go/boot-metadata.mjs')];
  try {
    const manifest = JSON.parse(readText(path.join(PROFILE_DIR, 'package.json')));
    for (const name of Object.keys(manifest.dependencies || {}).sort()) {
      const spec = manifest.dependencies[name];
      if (typeof spec !== 'string' || !spec.startsWith('link:')) continue;
      try {
        const stats = fs.statSync(path.join(spec.slice(5), 'package.json'));
        parts.push(`${name}:${stats.size}:${Math.trunc(stats.mtimeMs)}`);
      } catch { parts.push(`${name}:-`); }
    }
  } catch { parts.push('-'); }
  return parts.join('\n\u0000\n');
}

export function installMetadataCache() {
  const id = identity();
  let meta = new Map();
  let yaml = new Map();
  let loaded = false;
  let dirty = false;
  let saveTimer;
  function load() {
    if (loaded) return;
    loaded = true;
    try {
      const data = JSON.parse(readText(CACHE_FILE));
      if (!data || data.version !== VERSION) return;
      for (const [key, value] of data.yaml || []) yaml.set(key, value);
      if (data.identity === id) for (const [key, value] of data.meta || []) meta.set(key, value);
    } catch {}
  }
  function save() {
    if (!dirty) return;
    dirty = false;
    try {
      fs.mkdirSync(CACHE_DIR, { recursive: true });
      load();
      const tmp = CACHE_FILE + '.tmp';
      fs.writeFileSync(tmp, JSON.stringify({ version: VERSION, identity: id,
        meta: [...meta], yaml: [...yaml] }));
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
    meta.set(key, value === undefined ? UNDEFINED : value);
    scheduleSave();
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
          const pluginMarker = 'function readPluginMeta(specifier, parentURL) {';
          const pluginAt = modified.indexOf(pluginMarker);
          if (pluginAt !== -1 && modified.indexOf(pluginMarker, pluginAt + pluginMarker.length) === -1) {
            const replacement = pluginMarker +
              '\n\tconst __metaCache = globalThis[Symbol.for("dsh.go.pluginMeta")];' +
              '\n\tif (__metaCache !== void 0) return __metaCache(specifier, parentURL, readPluginMetaUncached);' +
              '\n\treturn readPluginMetaUncached(specifier, parentURL);\n}' +
              '\nfunction readPluginMetaUncached(specifier, parentURL) {';
            modified = modified.slice(0, pluginAt) + replacement + modified.slice(pluginAt + pluginMarker.length);
          }
          const yamlMarker = 'function parseEntryYaml(content) {';
          const yamlAt = modified.indexOf(yamlMarker);
          if (yamlAt !== -1 && modified.indexOf(yamlMarker, yamlAt + yamlMarker.length) === -1) {
            const replacement = yamlMarker +
              '\n\tconst __yamlCache = globalThis[Symbol.for("dsh.go.parseEntryYaml")];' +
              '\n\tif (__yamlCache !== void 0) return __yamlCache(content, parseEntryYamlUncached);' +
              '\n\treturn parseEntryYamlUncached(content);\n}' +
              '\nfunction parseEntryYamlUncached(content) {';
            modified = modified.slice(0, yamlAt) + replacement + modified.slice(yamlAt + yamlMarker.length);
          }
          if (modified !== source) return { ...result, source: modified };
        } catch {}
        return result;
      },
    });
  } catch {
    // Without the rewrite DSH still boots; it just reads the metadata again.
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
