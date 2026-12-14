// 海报多平台直分享引擎：支持一键复制高清图片、移动端系统原生文件分享、桌面端剪贴板直写与 8 大社交平台快捷发布。

import { formatDuration, localizeStatus, translate } from './locale.js';

const SHARE_URL = 'https://podhours.daipai.dev/';

/** 支持的社交分享平台配置。 */
export const POSTER_PLATFORMS = [
  { id: 'wechat', label: '微信 / 朋友圈', mode: 'app', appScheme: 'weixin://' },
  {
    id: 'xiaohongshu',
    label: '小红书',
    mode: 'hybrid',
    webUrl: () => 'https://creator.xiaohongshu.com/publish/publish',
  },
  {
    id: 'weibo',
    label: '微博',
    mode: 'web',
    webUrl: (caption) =>
      `https://service.weibo.com/share/share.php?url=${encodeURIComponent(SHARE_URL)}&title=${encodeURIComponent(caption)}`,
  },
  {
    id: 'qq',
    label: 'QQ / 空间',
    mode: 'hybrid',
    webUrl: (caption, title) =>
      `https://sns.qzone.qq.com/cgi-bin/qzshare/cgi_qzshare_onekey?url=${encodeURIComponent(SHARE_URL)}&title=${encodeURIComponent(title)}&summary=${encodeURIComponent(caption)}`,
  },
  {
    id: 'douyin',
    label: '抖音',
    mode: 'hybrid',
    webUrl: () => 'https://creator.douyin.com/',
  },
  {
    id: 'x',
    label: 'X',
    mode: 'web',
    webUrl: (caption) =>
      `https://x.com/intent/tweet?text=${encodeURIComponent(caption)}&url=${encodeURIComponent(SHARE_URL)}`,
  },
  {
    id: 'telegram',
    label: 'Telegram',
    mode: 'hybrid',
    webUrl: (caption) =>
      `https://t.me/share/url?url=${encodeURIComponent(SHARE_URL)}&text=${encodeURIComponent(caption)}`,
  },
  {
    id: 'instagram',
    label: 'Instagram',
    mode: 'hybrid',
    webUrl: () => 'https://www.instagram.com/',
  },
];

function isMobileBrowser() {
  return /Android|iPhone|iPad|iPod|HarmonyOS|Mobile/i.test(navigator.userAgent || '');
}

function blobToBase64(blob) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => {
      const result = String(reader.result || '');
      const idx = result.indexOf(',');
      resolve(idx >= 0 ? result.slice(idx + 1) : result);
    };
    reader.onerror = () => reject(new Error('read_failed'));
    reader.readAsDataURL(blob);
  });
}

/** 根据海报语言生成简洁直观的社交平台分享配文。 */
export function buildPosterCaption(report, personaTitle, language) {
  const duration = formatDuration(report?.totalSeconds || 0, language);
  const topDevice = report?.devices?.[0]?.name || '';
  const heading = translate('我的聆听人格', language);
  const isZh = /^zh/i.test(language || '');
  if (isZh) {
    const parts = [`🎧 ${heading}：${personaTitle}`, `累计聆听 ${duration}`];
    if (topDevice) parts.push(`主力耳机 ${topDevice}`);
    parts.push('#PodHours');
    return parts.join(' · ');
  }
  const parts = [`🎧 ${heading}: ${personaTitle}`, duration];
  if (topDevice) parts.push(topDevice);
  parts.push('#PodHours');
  return parts.join(' · ');
}

/** 优先调用桌面端原生剪贴板或浏览器 ClipboardItem 复制高清 PNG 海报。 */
export async function copyPosterPng(blob) {
  if (!blob) return false;
  if (window.podHoursDesktop?.sharePoster) {
    try {
      const pngBase64 = await blobToBase64(blob);
      const res = await window.podHoursDesktop.sharePoster({ pngBase64 });
      if (res?.copied) return true;
    } catch {
      // 回退至 Web Clipboard API
    }
  }
  if (navigator.clipboard?.write && typeof ClipboardItem !== 'undefined') {
    try {
      await navigator.clipboard.write([new ClipboardItem({ 'image/png': blob })]);
      return true;
    } catch {
      return false;
    }
  }
  return false;
}

/** 复制海报文字配文到剪贴板，方便在各平台发布框直接粘贴。 */
export async function copyPosterCaption(caption) {
  if (!caption) return false;
  if (navigator.clipboard?.writeText) {
    try {
      await navigator.clipboard.writeText(caption);
      return true;
    } catch {
      return false;
    }
  }
  return false;
}

/** 执行向指定社交平台分享海报的完整闭环（自动探测最优原生/桌面/网页通路）。 */
export async function sharePosterToPlatform({ platformId, png, caption, title, download, statusEl, language }) {
  if (!png) return;
  const target = POSTER_PLATFORMS.find((item) => item.id === platformId);
  if (!target) return;

  const canNativeFileShare = Boolean(navigator.share && navigator.canShare?.({ files: [png] }));
  const preferNativeAppSheet = isMobileBrowser() && canNativeFileShare && target.mode !== 'web';

  // 1. 移动端浏览器对微信 / 小红书 / 抖音 / QQ / Instagram / Telegram 优先直调系统文件分享面板
  if (preferNativeAppSheet) {
    try {
      await navigator.share({ files: [png], title: title || 'PodHours', text: caption });
      localizeStatus(statusEl, '已呼起系统分享，请选择对应平台发送高清海报。');
      return;
    } catch (err) {
      if (err?.name === 'AbortError') return;
    }
  }

  const webUrl = target.webUrl ? target.webUrl(caption, title || 'PodHours') : '';

  // 2. Electron 桌面端：原生将 PNG 写入系统剪贴板并安全唤起目标发布页
  if (window.podHoursDesktop?.sharePoster) {
    try {
      const pngBase64 = await blobToBase64(png);
      const res = await window.podHoursDesktop.sharePoster({
        pngBase64,
        fileName: png.name,
        openUrl: webUrl || '',
      });
      if (res?.copied) {
        localizeStatus(
          statusEl,
          webUrl
            ? `高清海报已复制到剪贴板并打开 ${translate(target.label, language)}，按 Ctrl+V / ⌘V 即可直接贴图发布。`
            : `高清海报已复制到剪贴板，打开 ${translate(target.label, language)} 直接粘贴即可发送。`
        );
        return;
      }
    } catch {
      // 失败则降级至浏览器通道
    }
  }

  // 3. 桌面浏览器或不支持文件直传的移动浏览器：先复制高清海报到剪贴板（失败则自动下载），再直达平台发布页
  const copied = await copyPosterPng(png);
  if (!copied && typeof download === 'function') {
    download(png, png.name);
  }

  if (webUrl) {
    window.open(webUrl, '_blank', 'noopener,noreferrer');
    localizeStatus(
      statusEl,
      copied
        ? `高清海报已复制到剪贴板并打开 ${translate(target.label, language)}，粘贴即可直接发图。`
        : `海报已下载保存并打开 ${translate(target.label, language)}，选中刚保存的图片即可发布。`
    );
    return;
  }

  // 4. 纯 App 平台（如桌面端微信）：若无网页发布入口，在复制/下载完成后尝试提示或支持时呼起系统分享
  if (canNativeFileShare) {
    try {
      await navigator.share({ files: [png], title: title || 'PodHours', text: caption });
      return;
    } catch (err) {
      if (err?.name === 'AbortError') return;
    }
  }
  localizeStatus(
    statusEl,
    copied
      ? `高清海报已复制到剪贴板，打开 ${translate(target.label, language)} 聊天或发布框直接粘贴即可发送。`
      : `海报已自动下载，打开 ${translate(target.label, language)} 选择刚保存的图片发送即可。`
  );
}

/** 统一绑定海报弹窗的复制、系统分享与 8 大社交平台直发交互。 */
export function bindPosterShareControls({ dialog, statusEl, download, getState, signal }) {
  const copyButton = dialog.querySelector('#poster-copy');
  const copyCaptionButton = dialog.querySelector('#poster-copy-caption');
  const shareButton = dialog.querySelector('#poster-share');
  const socialButtons = [...dialog.querySelectorAll('[data-poster-platform]')];

  copyButton?.addEventListener(
    'click',
    async () => {
      const { png } = getState();
      if (!png) return;
      const ok = await copyPosterPng(png);
      localizeStatus(
        statusEl,
        ok ? '高清海报已复制到剪贴板，可直接粘贴到任意应用。' : '当前浏览器不支持复制图片，请点击下载图片。'
      );
    },
    { signal }
  );
  copyCaptionButton?.addEventListener(
    'click',
    async () => {
      const { caption } = getState();
      if (!caption) return;
      const ok = await copyPosterCaption(caption);
      localizeStatus(statusEl, ok ? '分享配文已复制到剪贴板。' : '复制配文失败，请手动分享。');
    },
    { signal }
  );
  socialButtons.forEach((btn) => {
    btn.addEventListener(
      'click',
      () => {
        const { png, caption, title, language } = getState();
        if (!png) return;
        void sharePosterToPlatform({
          platformId: btn.dataset.posterPlatform,
          png,
          caption,
          title,
          download,
          statusEl,
          language,
        });
      },
      { signal }
    );
  });
  shareButton?.addEventListener(
    'click',
    async () => {
      const { png, caption, title, revision } = getState();
      if (!png) return;
      try {
        await navigator.share({ files: [png], title, text: caption });
      } catch (error) {
        if (error.name !== 'AbortError' && !signal.aborted && getState().revision === revision) {
          localizeStatus(statusEl, '系统分享暂不可用，可以下载图片或直接选择下方平台。');
        }
      }
    },
    { signal }
  );

  return {
    setReady(ready, png) {
      if (copyButton) copyButton.disabled = !ready;
      if (copyCaptionButton) copyCaptionButton.disabled = !ready;
      socialButtons.forEach((btn) => {
        btn.disabled = !ready;
      });
      if (shareButton) {
        const canShare = Boolean(ready && png && navigator.share && navigator.canShare?.({ files: [png] }));
        shareButton.hidden = !canShare;
        shareButton.disabled = !canShare;
      }
    },
  };
}
