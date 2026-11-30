import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";
import vm from "node:vm";

const shellDir = resolve(dirname(fileURLToPath(import.meta.url)), "..");

export function load(relPath) {
  const source = readFileSync(resolve(shellDir, relPath), "utf8").replace(/^\s*\.pragma library\s*$/m, "");
  const context = vm.createContext({});
  vm.runInContext(source, context, { filename: relPath });
  return context;
}

export const plain = (value) => JSON.parse(JSON.stringify(value));
