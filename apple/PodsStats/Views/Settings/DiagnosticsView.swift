import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// 懒生成诊断日志文件：仅在用户点击「导出 .log」时才拼接日志，避免在 SwiftUI body 刷新期间阻塞主线程。
private struct DiagnosticLogFile: Transferable {
    let configSummary: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .plainText) { file in
            let text = await MainActor.run {
                DiagnosticsLogger.shared.exportText(configSummary: file.configSummary)
            }
            return Data(text.utf8)
        }
        .suggestedFileName("PodsStats-Diagnostics.log")
    }
}

/// 诊断与调试日志视图：实时检视真机温控状态、内存占用、HealthKit 耗时与全量日志导出。
struct DiagnosticsView: View {
    @ObservedObject private var logger = DiagnosticsLogger.shared
    @EnvironmentObject private var preferences: Preferences
    @State private var filterLevel: DiagnosticLevel? = nil
    @State private var searchText = ""
    @State private var copiedToast = false
    @State private var displayLimit = 60

    private func computeFilteredEntries() -> [DiagnosticEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return logger.entries.reversed().filter { entry in
            if let filterLevel, entry.level != filterLevel { return false }
            if !q.isEmpty {
                return entry.category.localizedCaseInsensitiveContains(q)
                    || entry.message.localizedCaseInsensitiveContains(q)
            }
            return true
        }
    }

    private var thermalColor: Color {
        switch logger.thermalState {
        case .nominal: return ListeningTheme.mint
        case .fair: return ListeningTheme.amber
        case .serious, .critical: return ListeningTheme.rose
        @unknown default: return ListeningTheme.secondary
        }
    }

    var body: some View {
        let allFiltered = computeFilteredEntries()
        let visibleEntries = allFiltered.prefix(displayLimit)
        let remainingCount = max(0, allFiltered.count - visibleEntries.count)
        let configSummary = DiagnosticsLogger.configSummary(for: preferences)

        ListeningPage {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "thermometer.medium")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(thermalColor)
                        .frame(width: 44, height: 44)
                        .background(thermalColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.text("实时性能与温控诊断")).font(.headline)
                        Text(DiagnosticsLogger.thermalLabel(logger.thermalState))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(thermalColor)
                    }
                    Spacer()
                    Button {
                        logger.refreshSystemMetrics()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(ListeningCircleButtonStyle(size: 36))
                    .accessibilityLabel(L10n.text("刷新"))
                }

                ListeningMetrics(values: [
                    (L10n.text("驻留内存"), String(format: "%.1f MB", logger.residentMemoryMB)),
                    (L10n.text("健康样本"), "\(logger.lastSampleCount)"),
                    (L10n.text("读取 / 计算"), "\(logger.lastHealthLoadMs) / \(logger.lastStatsComputeMs) ms"),
                ])

                HStack(spacing: 10) {
                    Button {
                        UIPasteboard.general.string = logger.exportText(preferences: preferences)
                        copiedToast = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedToast = false }
                    } label: {
                        Label(copiedToast ? L10n.text("已复制全部日志") : L10n.text("复制诊断日志"),
                              systemImage: copiedToast ? "checkmark" : "doc.on.doc")
                            .frame(maxWidth: .infinity)
                    }
                    .listeningActionStyle()

                    ShareLink(
                        item: DiagnosticLogFile(configSummary: configSummary),
                        preview: SharePreview("PodsStats-Diagnostics.log")
                    ) {
                        Label(L10n.text("导出 .log"), systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .listeningActionStyle(prominent: true)
                }

                NavigationLink {
                    FeedbackView(includeDiagnosticsByDefault: true)
                } label: {
                    Label(L10n.text("带着这份日志去提反馈"), systemImage: "exclamationmark.bubble")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle()
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(L10n.text("运行流水日志")).listeningSectionHeading()
                    Spacer()
                    Button(L10n.text("清空")) { logger.clear() }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.rose)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(label: L10n.text("全部"), level: nil)
                        ForEach(DiagnosticLevel.allCases) { lvl in
                            filterChip(label: lvl.rawValue, level: lvl)
                        }
                    }
                }

                TextField(L10n.text("搜索模块或关键词"), text: $searchText)
                    .textFieldStyle(.plain)
                    .listeningFrostInput()
                    .onChange(of: searchText) { _ in displayLimit = 60 }

                if visibleEntries.isEmpty {
                    Text(L10n.text("当前过滤条件暂无日志记录。"))
                        .font(.subheadline)
                        .foregroundStyle(ListeningTheme.secondary)
                        .padding(.vertical, 12)
                } else {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(visibleEntries) { entry in
                            HStack(alignment: .top, spacing: 10) {
                                Text(entry.level.rawValue)
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(entry.level.tint)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(entry.level.tint.opacity(0.14), in: Capsule())
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(entry.category).font(.caption.weight(.semibold))
                                        Spacer()
                                        Text(entry.timestamp, format: .dateTime.hour().minute().second())
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(ListeningTheme.secondary)
                                    }
                                    Text(entry.message)
                                        .font(.caption)
                                        .foregroundStyle(ListeningTheme.text.opacity(0.9))
                                        .textSelection(.enabled)
                                }
                            }
                            .padding(10)
                            .background(ListeningTheme.surface.opacity(0.45), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    if remainingCount > 0 {
                        Button {
                            displayLimit += 100
                        } label: {
                            Text(L10n.format("加载更多日志（剩余 %lld 条）", Int64(remainingCount)))
                                .frame(maxWidth: .infinity)
                        }
                        .listeningActionStyle()
                    }
                }
            }
            .listeningPanel()
        }
        .navigationTitle(L10n.text("诊断与调试日志"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // 推迟到下一帧异步刷新系统指标，避免在导航推入转场首帧同步触发视图重绘。
            await Task.yield()
            logger.refreshSystemMetrics()
        }
    }

    private func filterChip(label: String, level: DiagnosticLevel?) -> some View {
        let selected = filterLevel == level
        return Button(label) {
            filterLevel = level
            displayLimit = 60
        }
            .font(.caption.weight(selected ? .semibold : .regular))
            .foregroundStyle(selected ? ListeningTheme.accent : ListeningTheme.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .listeningGlassControl(selected: selected, interactive: true)
            .buttonStyle(ListeningPressStyle())
    }
}
