// 快应用线上榜单接口：主域不可用时自动切到备用 API 域
import fetch from '@system.fetch';

export const ORIGINS = ['https://podhours.daipai.dev', 'https://podhours-api.daipai.dev'];
export const WEB_URL = 'https://podhours.daipai.dev/';

function fetchOnce(url) {
  return new Promise((resolve, reject) => {
    fetch.fetch({
      url,
      method: 'GET',
      responseType: 'json',
      success(res) {
        if (res.code >= 200 && res.code < 300 && res.data) {
          const data = typeof res.data === 'string' ? JSON.parse(res.data) : res.data;
          resolve(data);
        } else {
          reject(new Error(`HTTP ${res.code}`));
        }
      },
      fail(msg) {
        reject(new Error(String(msg || 'network error')));
      },
    });
  });
}

export async function getJson(path) {
  let lastError = null;
  for (const origin of ORIGINS) {
    try {
      return await fetchOnce(origin + path);
    } catch (err) {
      lastError = err;
    }
  }
  throw lastError || new Error('网络不可用');
}

export function fetchBoard(period) {
  return getJson(`/api/v2/board/${period}`);
}

export function fetchInsights() {
  return getJson('/api/v2/insights');
}
