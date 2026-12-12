import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: Preferences
    @Binding var requestingPermissions: Bool
    @Binding var showDataSource: Bool
    let source: ReportSource
    let importError: String?

    var body: some View {
        ListeningPage(wallpaper: .profile) {
            ListeningHeading(title: L10n.text("个人"))
            ProfileEditor()
            VStack(alignment: .leading, spacing: 12) {
                Button { showDataSource = true } label: {
                    rowLabel("数据来源", symbol: "heart.text.square", tint: ListeningTheme.mint,
                             detail: importError ?? source.title)
                }
                .buttonStyle(ListeningPressStyle())
                Divider()
                navigationRow("权限管理", symbol: "hand.raised", tint: ListeningTheme.blue) {
                    PermissionSettingsView(requestingPermissions: $requestingPermissions)
                }
                Divider()
                navigationRow("应用锁", symbol: "lock.shield", tint: ListeningTheme.mint) { AppLockSettings() }
                Divider()
                navigationRow("设置备份", symbol: "icloud", tint: ListeningTheme.blue) { SettingsBackupView() }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: Binding(
                    get: { preferences.dailyLimit > 0 },
                    set: { preferences.dailyLimit = $0 ? 60 : 0 }
                )) {
                    settingsHeading(L10n.text("每日时长目标"), symbol: "target", tint: ListeningTheme.amber)
                }
                if preferences.dailyLimit > 0 {
                    Stepper(Fmt.hm(Double(preferences.dailyLimit) * 60), value: $preferences.dailyLimit, in: 15...1440, step: 15)
                }
                Divider()
                navigationRow("每日聆听总结", symbol: "bell", tint: ListeningTheme.rose) { ListeningReminderView() }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                settingsHeading(L10n.text("外观与语言"), symbol: "paintpalette", tint: ListeningTheme.rose)
                ListeningThemePicker(title: L10n.text("主题"), selection: $preferences.theme)
                Divider()
                ListeningLanguagePicker(title: L10n.text("语言"), selection: $preferences.language)
                Divider()
                navigationRow("背景与图标", symbol: "photo.on.rectangle", tint: ListeningTheme.rose) { AppearanceOptions() }
                Divider()
                navigationRow("整理今日概览", symbol: "rectangle.3.group", tint: ListeningTheme.amber) { DailyLayoutView() }
                Divider()
                navigationRow("小组件预览", symbol: "rectangle.grid.1x2", tint: ListeningTheme.mint) { WidgetPreviewView() }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 8) {
                settingsHeading("PodsStats", symbol: "waveform", tint: ListeningTheme.blue)
                if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                    Text(L10n.format("版本 %@", version)).font(.caption).foregroundStyle(ListeningTheme.secondary)
                }
                Label(L10n.text("统计在设备上完成"), systemImage: "lock.shield")
                    .font(.subheadline)
                Divider()
                navigationRow("意见反馈", symbol: "bubble.left", tint: ListeningTheme.mint) { FeedbackView() }
                Divider()
                navigationRow("版本记录", symbol: "clock.arrow.circlepath", tint: ListeningTheme.amber) { AppReleaseHistoryView() }
            }
            .listeningPanel()
        }
    }

    private func settingsIcon(_ symbol: String, tint: Color) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 32, height: 32)
            .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 8))
            .accessibilityHidden(true)
    }

    private func settingsHeading(_ title: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            settingsIcon(symbol, tint: tint)
            Text(title).listeningSectionHeading()
        }
    }

    private func navigationRow<Destination: View>(_ title: String, symbol: String, tint: Color,
                                                  @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination().toolbar(.visible, for: .navigationBar)
        } label: {
            rowLabel(title, symbol: symbol, tint: tint)
        }
        .buttonStyle(ListeningPressStyle())
    }

    private func rowLabel(_ title: String, symbol: String, tint: Color, detail: String? = nil) -> some View {
        HStack(spacing: 12) {
            settingsIcon(symbol, tint: tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.text(title))
                if let detail { Text(detail).font(.caption).foregroundStyle(ListeningTheme.secondary) }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.forward")
                .font(.caption.weight(.semibold))
                .foregroundStyle(ListeningTheme.secondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}
