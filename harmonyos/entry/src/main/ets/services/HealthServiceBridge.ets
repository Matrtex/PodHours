import { common, Want } from '@kit.AbilityKit';
import { healthStore } from '@kit.HealthServiceKit';

export interface HarmonyHealthPayload {
  provider: string;
  vendorName: string;
  available: boolean;
  stepsAvg: number;
  sleepHours: number;
  restingHr: number;
  days: number;
  note: string;
}

const DAY_MS = 24 * 3600 * 1000;

/**
 * 鸿蒙健康服务桥接（@kit.HealthServiceKit）。
 * 读取前必须 init，并通过 requestAuthorizations 弹出系统授权；
 * 应用需在 AppGallery Connect 开通 Health Service Kit 并在 module.json5 配置 client_id，未配置时返回降级提示。
 */
export class HealthServiceBridge {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  baseStatus(note: string = ''): HarmonyHealthPayload {
    return {
      provider: 'HarmonyOS Health Service Kit',
      vendorName: '华为运动健康',
      available: true,
      stepsAvg: 0,
      sleepHours: 0,
      restingHr: 0,
      days: 0,
      note: note,
    };
  }

  private async sumField(dataType: healthStore.DataType, field: string, startTime: number, endTime: number): Promise<number[]> {
    const request: healthStore.SamplePointReadRequest = {
      samplePointDataType: dataType,
      startTime: startTime,
      endTime: endTime,
    };
    const points: healthStore.SamplePoint[] = await healthStore.readData(request);
    const values: number[] = [];
    for (const point of points) {
      const fields = point.fields as Record<string, number>;
      const value = fields[field] ?? 0;
      if (value > 0) {
        values.push(value);
      }
    }
    return values;
  }

  async readRecentSummary(): Promise<HarmonyHealthPayload> {
    try {
      await healthStore.init(this.context);
      const auth: healthStore.AuthorizationRequest = {
        readDataTypes: [healthStore.healthDataTypes.DAILY_ACTIVITIES, healthStore.healthDataTypes.HEART_RATE],
        writeDataTypes: [],
      };
      await healthStore.requestAuthorizations(this.context, auth);
    } catch (e) {
      return this.baseStatus('需在 AppGallery Connect 开通 Health Service Kit 并配置 client_id 后才能直读；可先导入华为运动健康隐私包，或使用本机耳机记录。');
    }

    const endTime = Date.now();
    const startTime = endTime - 30 * DAY_MS;
    let steps: number[] = [];
    let heartRates: number[] = [];
    try {
      steps = await this.sumField(healthStore.healthDataTypes.DAILY_ACTIVITIES, 'step', startTime, endTime);
    } catch (e) {
      steps = [];
    }
    try {
      heartRates = await this.sumField(healthStore.healthDataTypes.HEART_RATE, 'bpm', startTime, endTime)
        .then((list: number[]) => list.filter((v: number) => v > 30 && v < 220));
    } catch (e) {
      heartRates = [];
    }

    // 日常活动是按时段采样，先合计再除以 30 天得到日均步数
    const stepsTotal = steps.reduce((sum: number, v: number) => sum + v, 0);
    const stepsAvg = stepsTotal > 0 ? stepsTotal / 30 : 0;
    const restingHr = heartRates.length > 0 ? heartRates.reduce((sum: number, v: number) => sum + v, 0) / heartRates.length : 0;
    const payload = this.baseStatus(stepsAvg === 0 && restingHr === 0 ? '已连接鸿蒙健康服务，近 30 天暂无步数或心率记录。' : '');
    payload.stepsAvg = stepsAvg;
    payload.restingHr = restingHr;
    payload.days = 30;
    return payload;
  }

  async openHuaweiHealth(): Promise<boolean> {
    const want: Want = { bundleName: 'com.huawei.hmos.health' };
    try {
      await this.context.startAbility(want);
      return true;
    } catch (e) {
      return false;
    }
  }
}
