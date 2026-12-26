import { cpSync, existsSync, mkdirSync, rmSync } from "node:fs";
import { resolve } from "node:path";

const sourceDir = resolve(process.cwd(), "../content");
const targetDir = resolve(process.cwd(), "../app/build/web/content");

if (!existsSync(sourceDir)) {
  throw new Error(`Content directory not found: ${sourceDir}`);
}

if (existsSync(targetDir)) {
  rmSync(targetDir, { recursive: true, force: true });
}
mkdirSync(targetDir, { recursive: true });
cpSync(sourceDir, targetDir, { recursive: true });

console.log(`Synced versioned content: ${sourceDir} -> ${targetDir}`);
