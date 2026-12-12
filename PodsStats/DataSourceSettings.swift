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
            VStack(alignment: .leading, spacing: 14) {
                if hasBackup || source == .imported {
                    sourcePicker.listeningSegmentedPicker()
                        .disabled(importing)
                } else {
                    Label(ReportSource.health.title, systemImage: "heart.fill")
                        .foregroundStyle(ListeningTheme.mint)
                }
                if let exportDate {
                    Text(L10n.format("导出日期 %@", Fmt.date(exportDate))).font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
                if source == .health {
                    Picker(L10n.text("健康记录读取范围"), selection: $healthHistoryDays) {
                        Text(L10n.text("全部")).tag(0)
                        Text(L10n.text("今天")).tag(1)
                        Text(L10n.text("近 7 天")).tag(7)
                        Text(L10n.text("近 30 天")).tag(30)
                    }
                }
                Picker(L10n.text("计入聆听空档"), selection: $countedGap) {
                    Text(L10n.text("关闭")).tag(0)
                    ForEach([30, 60, 120, 180], id: \.self) { seconds in
                        Text(L10n.format("%lld 秒", Int64(seconds))).tag(seconds)
                    }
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

    private var sourcePicker: some View {
        Picker(L10n.text("数据来源"), selection: $source) {
            Text(ReportSource.health.title).tag(ReportSource.health)
            if hasBackup || source == .imported { Text(ReportSource.imported.title).tag(ReportSource.imported) }
        }
    }
}
