// dsh-app early URL announcement for `dsh web` (reached through local-web -> boot-cache).
//
// dsh-web-app prints `dsh web: http://...?token=...` only after the whole plugin tree
// settles. The HTTP listener and the launch-token plugin are usually ready earlier; when
// only trailing independent plugins (for example the remote-connection plugin) are still
// pending, the URL is already usable for the local app. This preload rewrites the exact
// announcement code in dsh-web-app's built module to publish that URL as soon as the token
// entry exists, while the original post-settle audit still runs and announces normally if
// this rewrite is skipped for a different engine build.
import { registerHooks } from 'node:module';
import { isMainThread } from 'node:worker_threads';

const TARGET_URL = 'file:///opt/dsh/node_modules/@deepseek-ai/dsh-web-app/lib/index.js';
const MARKER = '\t\tconst settled = ctx.get("loader")?.await();';

const directRoot = globalThis[Symbol.for('dsh.go.direct')]?.root;
if (isMainThread && process.argv[2] === 'web' && process.env.DSH_GO_BOOT_CACHE !== '0' && !directRoot) {
  try {
    registerHooks({
      load(url, context, nextLoad) {
        const result = nextLoad(url, context);
        if (url !== TARGET_URL) return result;
        try {
          let source = typeof result.source === 'string' ? result.source
            : Buffer.from(result.source).toString('utf8');
          if (source.includes(MARKER) && !source.includes('__dshEarlyAnnounce')) {
            const insert = `\t\tconst __dshEarlyAnnounce = () => {\n` +
              `\t\t\tif (lifetime.signal.aborted || ANNOUNCED_ROOTS.has(ctx[Context.root])) return;\n` +
              `\t\t\tif (ctx.get("webServer") !== void 0) {\n` +
              `\t\t\t\tconst early = [];\n` +
              `\t\t\t\tctx.emit(ctx.webServer, "webserver/entry-url", appRootUrl(), early);\n` +
              `\t\t\t\tif (early.some((entry) => entry.label === "dsh web" && entry.url)) { announceReady(); return; }\n` +
              `\t\t\t}\n` +
              `\t\t\tif ((ctx.get("loader")?.getTasks().length ?? 0) === 0) return;\n` +
              `\t\t\tconst timer = setTimeout(__dshEarlyAnnounce, 25);\n` +
              `\t\t\ttimer.unref?.();\n` +
              `\t\t};\n` +
              `\t\t__dshEarlyAnnounce();\n`;
            source = source.replace(MARKER, insert + MARKER);
            return { ...result, source };
          }
        } catch {}
        return result;
      },
    });
  } catch {
    // Without the rewrite the URL still appears once the loader settles.
  }
}
