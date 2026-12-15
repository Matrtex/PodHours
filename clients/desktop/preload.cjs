'use strict';

// 受限预加载脚本：仅向离线工作台暴露最小权限的本机 AI 与屏幕安全区 IPC 通道，保持 contextIsolation 与 sandbox 严格开启。
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('PodHoursLocalAI', {
  platform: process.platform,
  probe: () => ipcRenderer.invoke('podhours-ai:probe'),
  generate: (payload) => ipcRenderer.invoke('podhours-ai:generate', payload),
  cloudRequest: (payload) => ipcRenderer.invoke('podhours-ai:cloud-request', payload),
  abortCloudRequest: (requestId) => ipcRenderer.invoke('podhours-ai:cloud-abort', requestId),
  pickModel: () => ipcRenderer.invoke('podhours-ai:pick-model'),
  clearModel: () => ipcRenderer.invoke('podhours-ai:clear-model'),
});

contextBridge.exposeInMainWorld('podHoursDesktop', {
  platform: process.platform,
  arch: process.arch,
  probeDisplayInsets: () => ipcRenderer.invoke('podhours-display:probe'),
  downloadUpdate: (payload) => ipcRenderer.invoke('podhours-update:download', payload),
  sharePoster: (payload) => ipcRenderer.invoke('podhours-poster:share', payload),
  onDisplayInsets: (listener) => {
    if (typeof listener !== 'function') return () => {};
    const wrapped = (_event, payload) => listener(payload);
    ipcRenderer.on('podhours-display:insets', wrapped);
    return () => ipcRenderer.removeListener('podhours-display:insets', wrapped);
  },
});
