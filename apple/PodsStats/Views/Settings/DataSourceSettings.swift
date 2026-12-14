// 数据来源切换、健康记录范围、收听间隔空档与导出包导入设置页。

import SwiftUI
import UniformTypeIdentifiers

/// 数据来源、历史范围和统计口径共用一个入口，保留导入错误及移除确认。
struct DataSourceSettings: View {
    @Binding var source: ReportSource
    let hasBackup: Bool
    let exportDate: Date?
    let importing: Bool
    let importFile: (URL) -> Void
    let removeImport: () -> Void
    let importError: String?
    @State private var showImporter = false
    @State private var confirmRemove = false
    @State private var pickerError: String?
    @AppStorage("preferences.countedGap") private var countedGap = 60
    @AppStorage("preferences.healthHistoryDays") private var healthHistoryDays = 0

    var body: some View {
        ListeningPage {
            VStack(alignment: .leading, spacing: 0) {
                if hasBackup || source == .imported {
                    ListeningGlassMenuPicker(
                        title: L10n.text("数据来源"),
                        selection: $source,
                        options: ReportSource.allCases
                    ) { $0.title }
                    .disabled(importing)
                } else {
                    ListeningSettingsRow {
                        HStack {
                            Text(L10n.text("数据来源"))
                                .foregroundStyle(ListeningTheme.text)
                            Spacer(minLength: 8)
                            Label(ReportSource.health.title, systemImage: "heart.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ListeningTheme.mint)
                        }
                    }
                }
                if let exportDate {
                    Text(L10n.format("导出日期 %@", Fmt.date(exportDate))).font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                        .padding(.bottom, 8)
                }
                if source == .health {
                    ListeningSettingsDivider()
                    ListeningGlassMenuPicker(
                        title: L10n.text("健康记录读取范围"),
                        selection: $healthHistoryDays,
                        options: [0, 1, 7, 30]
                    ) { days in
                        switch days {
                        case 0: return L10n.text("全部")
                        case 1: return L10n.text("今天")
                        case 7: return L10n.text("近 7 天")
                        case 30: return L10n.text("近 30 天")
                        default: return "\(days)"
                        }
                    }
                }
                ListeningSettingsDivider()
                ListeningGlassMenuPicker(
                    title: L10n.text("计入聆听空档"),
                    selection: $countedGap,
                    options: [0, 30, 60, 120, 180, 300]
                ) { seconds in
                    seconds == 0 ? L10n.text("关闭") : L10n.format("%lld 秒", Int64(seconds))
                }
            }
            .listeningPanel()
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    showImporter = true
                } label: {
                    Label(L10n.text("导入健康 ZIP 或 XML"), systemImage: "square.and.arrow.down")
                }
                .listeningActionStyle(prominent: true)
                .tint(ListeningTheme.mint)
                .disabled(importing)
                if importing { ProgressView(L10n.text("正在导入…")) }
                if let error = importError ?? pickerError { Text(error).font(.caption).foregroundStyle(ListeningTheme.warning) }
                if hasBackup {
                    Button(L10n.text("移除导入记录"), role: .destructive) { confirmRemove = true }
                        .disabled(importing)
                }
                Text(L10n.text("在 iPhone 健康 App 的个人资料页导出全部健康数据。导入后可单独查看该文件，数据仅存储在本机。"))
                    .font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.text("常见问题"))
                    .listeningSectionHeading()
                DisclosureGroup(L10n.text("为什么部分耳机没有显示记录？")) {
                    Text(L10n.text("「健康」只记录 iPhone 估算的耳机播放音量，AirPods、Beats 以及支持苹果音频暴露测量的设备才会有数据。可在「健康 → 浏览 → 听觉 → 耳机音频音量」确认。"))
                        .font(.footnote)
                        .foregroundStyle(ListeningTheme.secondary)
                        .padding(.top, 4)
                }
                Divider()
                DisclosureGroup(L10n.text("导出包很大，导入会卡顿吗？")) {
                    Text(L10n.text("不会一次性载入全部内存，应用使用流式后台解压扫描。文件本身仅在本机读取处理，不会上传任何服务器；只有主动加入公开排行榜时才提交汇总时长。"))
                        .font(.footnote)
                        .foregroundStyle(ListeningTheme.secondary)
                        .padding(.top, 4)
                }
            }
            .listeningPanel()
        }
        .navigationTitle(L10n.text("数据来源"))
        .toolbar(.visible, for: .navigationBar)
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.zip, .xml]) { result in
            switch result {
            case .success(let file):
                pickerError = nil
                importFile(file)
            case .failure(let error): pickerError = error.localizedDescription
            }
        }
        .confirmationDialog(L10n.text("移除导入记录？"), isPresented: $confirmRemove, titleVisibility: .visible) {
            Button(L10n.text("移除"), role: .destructive, action: removeImport)
        }
    }
}
