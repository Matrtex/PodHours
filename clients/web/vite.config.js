import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const rootDir = path.dirname(fileURLToPath(import.meta.url));
const serverWebDir = path.resolve(rootDir, '../../server/web');

// Vite 仅编译 React 组件树并输出为固定路径 ES 模块到 ../../server/web/scripts，
// 保留原 13 份 CSS、设备目录、Worker 与静态资产零变动，同时 100% 兼容 Electron / Android / 鸿蒙 / Pages。
export default defineConfig({
  root: rootDir,
  publicDir: false,
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      '/api': 'http://127.0.0.1:8765',
      '/assets': {
        target: 'http://127.0.0.1:8765',
        changeOrigin: true,
      },
      '/manifest.webmanifest': 'http://127.0.0.1:8765',
      '/sw.js': 'http://127.0.0.1:8765',
    },
  },
  build: {
    outDir: path.resolve(serverWebDir, 'scripts'),
    emptyOutDir: false,
    sourcemap: false,
    manifest: false,
    minify: 'esbuild',
    rollupOptions: {
      input: path.resolve(rootDir, 'src/main.jsx'),
      output: {
        format: 'es',
        entryFileNames: 'react-app.js',
        chunkFileNames: 'react-[name].js',
        manualChunks(id) {
          if (id.includes('node_modules')) return 'vendor';
        },
      },
    },
  },
});
