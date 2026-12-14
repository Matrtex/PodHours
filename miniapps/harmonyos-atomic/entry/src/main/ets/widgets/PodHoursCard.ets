const cardStorage = new LocalStorage();

/**
 * PodHours 桌面万能服务卡片（2*2 / 2*4 自适应深色玻璃风格）。
 */
@Entry(cardStorage)
@Component
struct PodHoursCard {
  @LocalStorageProp('title') title: string = 'PodHours 轻听';
  @LocalStorageProp('headline') headline: string = 'WHO 80 dB 安全护耳';
  @LocalStorageProp('subtitle') subtitle: string = '免安装即点即用 · 1,777 款设备';
  @LocalStorageProp('whoPct') whoPct: number = 38;
  @LocalStorageProp('updatedAt') updatedAt: string = '实时';

  private launchTab(tab: string): void {
    postCardAction(this, {
      action: 'router',
      abilityName: 'EntryAbility',
      params: { tab },
    });
  }

  build() {
    Column({ space: 8 }) {
      Row() {
        Text(this.title)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#7CE8D3')
        Blank()
        Text(this.updatedAt)
          .fontSize(10)
          .fontColor('#8B95A5')
      }
      .width('100%')

      Text(this.headline)
        .fontSize(16)
        .fontWeight(FontWeight.Bolder)
        .fontColor('#EEF2F6')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.subtitle)
        .fontSize(11)
        .fontColor('#8B95A5')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: 8 }) {
        Button('轻工作台')
          .height(28)
          .fontSize(12)
          .fontColor('#062A24')
          .backgroundColor('#7CE8D3')
          .borderRadius(14)
          .layoutWeight(1)
          .onClick(() => this.launchTab('lite'))

        Button('榜单')
          .height(28)
          .fontSize(12)
          .fontColor('#EEF2F6')
          .backgroundColor('#1F2833')
          .borderRadius(14)
          .layoutWeight(1)
          .onClick(() => this.launchTab('board'))
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('100%')
    .height('100%')
    .padding(14)
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#0B0F14')
    .onClick(() => this.launchTab('lite'))
  }
}
