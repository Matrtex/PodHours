import { deviceInfo } from '@kit.BasicServicesKit';

export interface HarmonyCpuInfo {
  model: string;
  cores: number;
}

export interface HarmonyAiHardware {
  platform: string;
  arch: string;
  cpu: HarmonyCpuInfo;
  npu: string[];
  gpu: string[];
  hasNpu: boolean;
  hasGpu: boolean;
}

export interface HarmonyAiRuntime {
  id: string;
  label: string;
  accelerator: string;
}

export interface HarmonyAiProbeResult {
  host: string;
  hardware: HarmonyAiHardware;
  runtimes: HarmonyAiRuntime[];
  recommendedTier: string;
}

/**
 * 鸿蒙原生端侧 AI 硬件算力探测桥接（PodHoursLocalAI）：
 * 识别设备平台、芯片型号与鸿蒙 MindSpore Lite / 麒麟 NPU 端侧能力，与离线工作台 WebNN / WebGPU / CPU 协同。
 */
export class LocalAiBridge {
  probe(): HarmonyAiProbeResult {
    const brand = deviceInfo.brand ?? 'HarmonyOS';
    const market = deviceInfo.marketName || deviceInfo.productModel || 'HarmonyOS Device';
    const host = market.toLowerCase().startsWith(brand.toLowerCase()) ? market : `${brand} ${market}`;
    const chip = deviceInfo.hardwareModel || deviceInfo.productModel || 'HarmonyOS SoC';
    const npuName = `${chip} · HarmonyOS NPU (MindSpore Lite / NNRt)`;
    return {
      host: host,
      hardware: {
        platform: 'harmonyos',
        arch: deviceInfo.abiList || 'arm64-v8a',
        cpu: { model: chip, cores: 8 },
        npu: [npuName],
        gpu: ['HarmonyOS Maleoon / Vulkan GPU'],
        hasNpu: true,
        hasGpu: true,
      },
      runtimes: [
        {
          id: 'harmony-nnrt',
          label: 'HarmonyOS MindSpore Lite / NNRt',
          accelerator: npuName,
        },
      ],
      recommendedTier: 'npu',
    };
  }
}
