import { formBindingData, FormExtensionAbility, formInfo, formProvider } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';

interface CardPayload {
  title: string;
  headline: string;
  subtitle: string;
  whoPct: number;
  updatedAt: string;
}

/**
 * 桌面万能服务卡片生命周期管理（支持 2*2 与 2*4 尺寸刷新与交互）。
 */
export default class EntryFormAbility extends FormExtensionAbility {
  private buildPayload(): formBindingData.FormBindingData {
    const now = new Date();
    const hh = String(now.getHours()).padStart(2, '0');
    const mm = String(now.getMinutes()).padStart(2, '0');
    const data: CardPayload = {
      title: 'PodHours 轻听',
      headline: 'WHO 80 dB 安全护耳',
      subtitle: '免安装即点即用 · 1,777 款设备目录',
      whoPct: 38,
      updatedAt: `${hh}:${mm} 更新`,
    };
    return formBindingData.createFormBindingData(data);
  }

  onAddForm(_want: Want): formBindingData.FormBindingData {
    return this.buildPayload();
  }

  onUpdateForm(formId: string): void {
    formProvider.updateForm(formId, this.buildPayload()).catch(() => {
      // 卡片已移除或后台限频时忽略
    });
  }

  onFormEvent(formId: string, _message: string): void {
    this.onUpdateForm(formId);
  }

  onAcquireFormState(_want: Want): formInfo.FormState {
    return formInfo.FormState.READY;
  }
}
