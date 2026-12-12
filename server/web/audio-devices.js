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

// 在用户打开设备相关页面后才查询浏览器可选公开的机型。
export async function hostName() {
  try {
    const details = await navigator.userAgentData?.getHighEntropyValues?.(['model']);
    return details?.model?.trim() || platformName();
  } catch {
    return platformName();
  }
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
