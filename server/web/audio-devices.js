export const inAndroidApp = location.origin === 'https://appassets.androidplatform.net';

export function platformName() {
  if (inAndroidApp) return 'Android';
  const platform = navigator.userAgentData?.platform || navigator.platform || navigator.userAgent;
  if (/Android/i.test(platform) || /Android/i.test(navigator.userAgent)) return 'Android';
  if (/iPhone|iPad|iPod/i.test(platform) || (/Mac/i.test(platform) && navigator.maxTouchPoints > 1)) return 'iOS / iPadOS';
  if (/Win/i.test(platform)) return 'Windows';
  if (/Mac/i.test(platform)) return 'macOS';
  if (/Linux/i.test(platform)) return 'Linux';
  return '';
}

// 浏览器可隐藏具体型号。iPadOS 的桌面 UA 与 Mac 共享平台名，不按屏幕尺寸推断代际。
export async function hostName() {
  const platform = platformName();
  if (platform === 'iOS / iPadOS') {
    return navigator.userAgent.match(/iPhone|iPad|iPod/i)?.[0] || 'iPad';
  }
  try {
    const details = await navigator.userAgentData?.getHighEntropyValues?.(['model']);
    const model = details?.model?.trim();
    if (model && model !== 'K') return model;
  } catch {
    // 浏览器策略可能单独禁止高熵提示，保留已对网页公开的平台信息。
  }
  return platform;
}

export const audioBridge = inAndroidApp && window.PodHoursAudio?.postMessage ? window.PodHoursAudio : null;
export const canChooseOutput = !inAndroidApp && isSecureContext
  && typeof navigator.mediaDevices?.selectAudioOutput === 'function';

// 浏览器只枚举已公开的输出，不申请录音权限，也不推断实际播放路由。
export async function browserOutputs() {
  const devices = await navigator.mediaDevices?.enumerateDevices?.();
  const outputs = devices?.filter((device) => device.kind === 'audiooutput' && device.label) ?? [];
  return [...new Set(outputs.map((device) => device.label))];
}

// 仅在用户点击后申请标准电池服务。部分设备支持该服务，但广播时不携带服务标识。
export async function bluetoothBattery(signal) {
  let device;
  try {
    device = await navigator.bluetooth.requestDevice({
      acceptAllDevices: true, optionalServices: ['battery_service'],
    });
  } catch (error) {
    // 只将选择器取消视为放弃，连接后找不到电池服务需要显示错误。
    if (error.name === 'NotFoundError') return;
    throw error;
  }
  if (signal.aborted) return;
  const server = device.gatt;
  const alreadyConnected = server.connected;
  const disconnect = () => {
    if (!alreadyConnected && server.connected) server.disconnect();
  };
  signal.addEventListener('abort', disconnect, { once: true });
  try {
    if (!alreadyConnected) await server.connect();
    if (signal.aborted) return;
    const service = await server.getPrimaryService('battery_service');
    const characteristic = await service.getCharacteristic('battery_level');
    const value = await characteristic.readValue();
    const percent = value.getUint8(0);
    if (percent > 100) throw new RangeError('Invalid Bluetooth Battery Level');
    return { name: device.name || 'Bluetooth', percent };
  } finally {
    signal.removeEventListener('abort', disconnect);
    disconnect();
  }
}
