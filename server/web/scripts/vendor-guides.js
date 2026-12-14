// 多厂商健康数据导出指南：覆盖 Apple、华为/鸿蒙、三星、小米/Zepp、OPPO、vivo、荣耀与 Google Health Connect（全部 11 门网页语言由 t() 统一驱动）。
import { localeEvent, t } from './locale.js';
import { inHarmonyApp } from './audio-devices.js';

const VENDORS = [
  {
    id: 'apple',
    label: 'Apple 健康',
    badge: '原生支持耳机分贝 + 时长（ZIP / XML）',
    title: '从 iPhone 导出健康数据',
    steps: [
      ['打开「健康」App，轻点右上角个人头像', '在「健康数据」或底部菜单进入导出页面'],
      ['轻点「导出所有健康数据」并确认', 'iPhone 会在数十秒内把健康档案打包成压缩文件'],
      ['存到「文件」，回到这里选取或拖入', '建议优先保存到「我的 iPhone」本地目录，避免 iCloud 尚未下载完整'],
    ],
  },
  {
    id: 'huawei',
    label: '华为 · 鸿蒙',
    badge: '支持隐私包 JSON/ZIP + 鸿蒙原生 AudioKit / 健康服务',
    title: '从华为运动健康 / 鸿蒙导出与直读',
    steps: [
      [
        '打开「华为运动健康」→ 我的 → 隐私管理 → 获取个人数据副本',
        '华为隐私中心会打包 JSON/ZIP 健康归档（含步数、睡眠、心率与听力/噪声记录）',
      ],
      [
        '鸿蒙 HarmonyOS NEXT 用户可直接使用 PodHours 鸿蒙原生版',
        '通过 @kit.AudioKit 识别 FreeBuds 等耳机与音量估算，并经 @kit.HealthServiceKit 读取系统健康摘要',
      ],
      ['将隐私导出包或本机导出的 JSON 直接拖入上方', '所有文件均在本机浏览器/端侧解析，不经过任何云端中转'],
    ],
  },
  {
    id: 'samsung',
    label: '三星健康',
    badge: '支持导出 ZIP/CSV + Android Health Connect',
    title: '从 Samsung Health 导出与接入',
    steps: [
      [
        '打开「三星健康」→ 右上角菜单 → 设置 → 下载个人数据',
        '三星会在本地目录生成含 com.samsung.health.* CSV/JSON 的归档包',
      ],
      ['在设置中同步开启「Health Connect」权限', '可在 PodHours Android App 内直接汇总近 30 天步数、睡眠与心率'],
      [
        '拖入三星导出 ZIP/CSV，或开启 App 本机耳机监听',
        '因三星未开放第三方直读耳机分贝，可结合本机监听记录自动生成完整报告',
      ],
    ],
  },
  {
    id: 'xiaomi',
    label: '小米 / Zepp',
    badge: '支持小米隐私导出 CSV/JSON/ZIP + 本机监听',
    title: '从小米运动健康 / Zepp 导出数据',
    steps: [
      [
        '登录小米隐私中心（privacy.mi.com）或小米运动健康 → 设置 → 隐私 → 导出数据',
        '勾选运动健康与音频相关记录，下载 ZIP/CSV（含 hlth_center_*.csv）',
      ],
      ['在小米运动健康中打开「同步至 Health Connect」', '在 PodHours Android App 内一键读取同步后的健康摘要'],
      ['将 ZIP / CSV / JSON 拖入上方，或用本机耳机记录生成报告', '完整兼容小米嵌入式 JSON CSV 列格式与 PodHours JSON'],
    ],
  },
  {
    id: 'oppo',
    label: 'OPPO / 一加',
    badge: '支持欢太健康 OHealth 归档 + Health Connect',
    title: '从 OPPO 欢太健康 (OHealth) 导出与接入',
    steps: [
      [
        '打开「欢太健康 / OHealth」→ 我的 → 设置 → 隐私 → 获取个人数据',
        '或前往欢太隐私中心导出健康归档（ZIP / JSON / CSV）',
      ],
      ['在 OHealth 设置中关联 Android Health Connect', 'PodHours Android 可直接读取步数、睡眠与静息心率摘要'],
      [
        '开启 PodHours 本机耳机记录自动沉淀每日佩戴时长',
        '由于系统未开放耳机分贝给第三方 App，本机记录按蓝牙耳机与音量估算 dB',
      ],
    ],
  },
  {
    id: 'vivo',
    label: 'vivo / iQOO',
    badge: '支持 vivo 隐私导出包 + Health Connect',
    title: '从 vivo 健康导出与接入',
    steps: [
      ['打开「vivo 健康」→ 我的 → 设置 → 隐私设置 → 导出个人数据', '系统将生成标准 JSON / CSV / ZIP 健康数据包'],
      [
        '在 OriginOS 隐私与健康中开启 Health Connect 互通（若机型支持）',
        '方便 PodHours Android 汇总近 30 天日常健康指标',
      ],
      ['拖入导出包或开启本机耳机记录，一键生成完整可视化报告', '可随时导出 PodHours 通用 JSON，跨手机/电脑无缝迁移'],
    ],
  },
  {
    id: 'honor',
    label: '荣耀健康',
    badge: '支持荣耀运动健康 JSON/ZIP + 本机监听',
    title: '从荣耀运动健康导出与接入',
    steps: [
      ['打开「荣耀运动健康」→ 我的 → 隐私管理 → 获取个人数据副本', '下载包含健康明细的 ZIP / JSON 压缩包'],
      ['通过 PodHours Android 版开启本机耳机监听记录', '自动识别当前连接的蓝牙/USB 耳机并记录每日聆听时长与估算声压'],
      ['直接拖入荣耀导出包或一键载入本机记录', '原始数据始终保存在本地，绝不上传任何第三方服务器'],
    ],
  },
  {
    id: 'google',
    label: 'Google / 通用',
    badge: 'Health Connect 直读 + Takeout / CSV / JSON 通用导入',
    title: 'Android Health Connect 与通用 CSV / JSON',
    steps: [
      [
        'Android 14+ 设备内置「Health Connect」，旧机可在应用商店安装',
        '在 PodHours Android 上方点击「读取 Health Connect」即可授权读取步数/睡眠/心率',
      ],
      [
        'Android 系统目前未向第三方公开耳机分贝接口（Sound Dose）',
        '因此 PodHours 在 Android 与鸿蒙原生端均提供「本机耳机记录」，自动沉淀耳机佩戴历史',
      ],
      [
        '支持导入 Google Takeout 及任意标准 CSV / JSON 听力记录',
        '列名含 start/end/duration/db/device 即可自动识别生成全套报告',
      ],
    ],
  },
];

function detectDefaultVendor() {
  if (inHarmonyApp || /HarmonyOS|OpenHarmony|HUAWEI|HMSCore/i.test(navigator.userAgent)) return 'huawei';
  const ua = navigator.userAgent;
  if (/HONOR|Hihonor/i.test(ua)) return 'honor';
  if (/Samsung|SM-|Galaxy/i.test(ua)) return 'samsung';
  if (/Xiaomi|Redmi|POCO|Mi\s|MIUI|HyperOS/i.test(ua)) return 'xiaomi';
  if (/OPPO|OnePlus|realme|CPH|ColorOS/i.test(ua)) return 'oppo';
  if (/vivo|iQOO|OriginOS|V\d{4}/i.test(ua)) return 'vivo';
  if (/Android/i.test(ua)) return 'google';
  return 'apple';
}

export function installVendorGuides() {
  const card = document.getElementById('guide-export-card');
  const titleEl = document.getElementById('guide-export-title');
  const tabsEl = document.getElementById('vendor-guide-tabs');
  const badgeEl = document.getElementById('vendor-guide-badge');
  const stepsEl = document.getElementById('vendor-export-steps');
  if (!card || !titleEl || !tabsEl || !stepsEl) return;

  let activeId = detectDefaultVendor();

  function render() {
    const current = VENDORS.find((v) => v.id === activeId) ?? VENDORS[0];
    titleEl.textContent = t(current.title);
    if (badgeEl) {
      badgeEl.textContent = t(current.badge);
      badgeEl.hidden = false;
    }

    tabsEl.replaceChildren(
      ...VENDORS.map((vendor) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'vendor-tab-chip';
        btn.setAttribute('role', 'tab');
        btn.setAttribute('aria-selected', String(vendor.id === current.id));
        btn.dataset.vendor = vendor.id;
        btn.textContent = t(vendor.label);
        btn.addEventListener('click', () => {
          activeId = vendor.id;
          render();
        });
        return btn;
      })
    );

    stepsEl.replaceChildren(
      ...current.steps.map(([head, desc]) => {
        const li = document.createElement('li');
        const wrap = document.createElement('div');
        const b = document.createElement('b');
        b.textContent = t(head);
        const span = document.createElement('span');
        span.textContent = t(desc);
        wrap.append(b, span);
        li.append(wrap);
        return li;
      })
    );
  }

  window.addEventListener(localeEvent, render);
  render();
}
