'use strict';

// 受限预加载脚本：仅向离线工作台暴露最小权限的本机 AI IPC 通道，保持 contextIsolation 与 sandbox 严格开启。
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('PodHoursLocalAI', {
  platform: process.platform,
  probe: () => ipcRenderer.invoke('podhours-ai:probe'),
  generate: (payload) => ipcRenderer.invoke('podhours-ai:generate', payload),
  pickModel: () => ipcRenderer.invoke('podhours-ai:pick-model'),
  clearModel: () => ipcRenderer.invoke('podhours-ai:clear-model'),
});
