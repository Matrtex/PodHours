#!/usr/bin/env node
// 将 server/web 静态工作台资源同步复制到 HarmonyOS entry/src/main/resources/rawfile/web 目录。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const harmonyRoot = path.resolve(scriptDir, '..');
const srcWeb = path.resolve(harmonyRoot, '..', '..', 'server', 'web');
const dstWeb = path.resolve(harmonyRoot, 'entry', 'src', 'main', 'resources', 'rawfile', 'web');

if (!fs.existsSync(srcWeb)) {
  console.error(`[PodHours HarmonyOS] 未找到前端资源目录: ${srcWeb}`);
  process.exit(1);
}

function copyDirRecursive(src, dst) {
  fs.mkdirSync(dst, { recursive: true });
  for (const entry of fs.readdirSync(src, { withFileTypes: true })) {
    const s = path.join(src, entry.name);
    const d = path.join(dst, entry.name);
    if (entry.isDirectory()) {
      copyDirRecursive(s, d);
    } else if (entry.isFile()) {
      fs.copyFileSync(s, d);
    }
  }
}

fs.rmSync(dstWeb, { recursive: true, force: true });
copyDirRecursive(srcWeb, dstWeb);
console.log(`[PodHours HarmonyOS] 已同步离线工作台资源 -> ${dstWeb}`);
