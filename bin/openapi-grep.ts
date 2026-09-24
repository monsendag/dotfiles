#!/usr/bin/env -S deno run --allow-read --allow-write --allow-run

import { parseArgs } from "jsr:@std/cli/parse-args";
import { stringify as yamlStringify } from "jsr:@std/yaml";

type Json = any;

const HTTP_METHODS = new Set([
  "get","put","post","delete","options","head","patch","trace",
]);

const args = parseArgs(Deno.args, {
  boolean: ["invert", "path-only", "list", "stats", "yaml"],
  string: ["method", "tag", "operation-id"],
  alias: {
    m: "method",
    t: "tag",
    o: "operation-id",
  },
});

const pattern = args._[0]?.toString() ?? ".*";
const rx = new RegExp(pattern);

const input = await new Response(Deno.stdin.readable).text();
const spec = JSON.parse(input);

function matchOperation(path: string, method: string, op: Json): boolean {
  let ok = rx.test(path);

  if (args.invert) ok = !ok;

  if (ok && args.method) {
    ok &&= method.toUpperCase() === String(args.method).toUpperCase();
  }

  if (ok && args.tag) {
    ok &&= (op.tags ?? []).includes(args.tag);
  }

  if (ok && args["operation-id"]) {
    ok &&= new RegExp(String(args["operation-id"])).test(op.operationId ?? "");
  }

  return ok;
}

const selectedPaths: Record<string, Json> = {};
const usedTags = new Set<string>();
const securitySchemes = new Set<string>();

for (const [path, pathItem] of Object.entries(spec.paths ?? {})) {
  const retained: Json = {};

  for (const [method, op] of Object.entries(pathItem as Json)) {
    if (!HTTP_METHODS.has(method)) {
      retained[method] = op;
      continue;
    }

    if (matchOperation(path, method, op)) {
      if (args["path-only"]) {
        selectedPaths[path] = pathItem;
        break;
      }

      retained[method] = op;

      for (const tag of op.tags ?? []) usedTags.add(tag);

      for (const sec of op.security ?? []) {
        for (const key of Object.keys(sec)) securitySchemes.add(key);
      }
    }
  }

  if (!args["path-only"] && Object.keys(retained).some(k => HTTP_METHODS.has(k))) {
    selectedPaths[path] = retained;
  }
}

if (args.list) {
  for (const [path, item] of Object.entries(selectedPaths)) {
    for (const method of Object.keys(item)) {
      if (HTTP_METHODS.has(method)) {
        console.log(`${method.toUpperCase().padEnd(7)} ${path}`);
      }
    }
  }
  Deno.exit(0);
}

function collectRefs(node: Json, refs: Set<string>) {
  if (!node || typeof node !== 'object') return;
  if (Array.isArray(node)) {
    for (const n of node) collectRefs(n, refs);
    return;
  }
  if (typeof node.$ref === 'string') refs.add(node.$ref);
  for (const v of Object.values(node)) collectRefs(v, refs);
}

const refs = new Set<string>();
collectRefs(selectedPaths, refs);

const outComponents: Json = {};

while (true) {
  const before = refs.size;

  for (const ref of [...refs]) {
    const m = ref.match(/^#\/components\/([^/]+)\/([^/]+)$/);
    if (!m) continue;

    const [, section, name] = m;
    const source = spec.components?.[section]?.[name];
    if (!source) continue;

    outComponents[section] ??= {};
    if (outComponents[section][name]) continue;

    outComponents[section][name] = source;
    collectRefs(source, refs);
  }

  if (refs.size === before) break;
}

if (securitySchemes.size && spec.components?.securitySchemes) {
  outComponents.securitySchemes ??= {};
  for (const name of securitySchemes) {
    if (spec.components.securitySchemes[name]) {
      outComponents.securitySchemes[name] = spec.components.securitySchemes[name];
    }
  }
}

const result: Json = {
  openapi: spec.openapi,
  info: spec.info,
  paths: selectedPaths,
};

for (const key of [
  'servers',
  'externalDocs',
  'jsonSchemaDialect',
]) {
  if (spec[key] !== undefined) result[key] = spec[key];
}

if (Object.keys(outComponents).length) {
  result.components = outComponents;
}

if (spec.tags) {
  result.tags = spec.tags.filter((t: Json) => usedTags.has(t.name));
}

if (args.stats) {
  console.error(JSON.stringify({
    paths: Object.keys(selectedPaths).length,
    operations: Object.values(selectedPaths)
      .flatMap((p: any) => Object.keys(p))
      .filter(m => HTTP_METHODS.has(m)).length,
    components: Object.values(outComponents)
      .reduce((a: number, b: any) => a + Object.keys(b).length, 0),
  }, null, 2));
}

if (args.yaml) {
  console.log(yamlStringify(result));
} else {
  console.log(JSON.stringify(result, null, 2));
}
