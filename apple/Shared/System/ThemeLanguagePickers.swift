import SwiftUI

/// 带搜索栏、常规分组与「全球节日」二级折叠区（含自动日期切换）的主题配色选择器弹窗。
struct SearchableThemePickerView: View {
    @Binding var selection: ThemeChoice
    @Environment(\.dismiss) private var dismiss
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true
    @State private var query = ""
    @State private var holidayExpanded = false

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func matches(_ choice: ThemeChoice) -> Bool {
        guard !trimmedQuery.isEmpty else { return true }
        return choice.title.localizedCaseInsensitiveContains(trimmedQuery)
            || choice.searchKeywords.localizedCaseInsensitiveContains(trimmedQuery)
    }

    private var filteredRegular: [ThemeChoice] {
        ThemeChoice.regularCases.filter(matches)
    }

    private var filteredFestivals: [ThemeChoice] {
        ThemeChoice.festivalCases.filter(matches)
    }

    private var todayHoliday: ThemeChoice? {
        ThemeChoice.automaticFestival()
    }

    var body: some View {
        let effectiveToday = todayHoliday
        let isSearching = !trimmedQuery.isEmpty
        let expandHolidays = isSearching ? !filteredFestivals.isEmpty : holidayExpanded
        NavigationStack {
            List {
                if !filteredRegular.isEmpty {
                    Section {
                        ForEach(filteredRegular) { choice in
                            themeRow(choice, todayHoliday: effectiveToday)
                        }
                    }
                }
                if !filteredFestivals.isEmpty || !isSearching {
                    Section {
                        DisclosureGroup(
                            isExpanded: Binding(
                                get: { expandHolidays },
                                set: { holidayExpanded = $0 }
                            )
                        ) {
                            Toggle(isOn: $autoHoliday) {
                                Label(L10n.text("按节日日期自动切换"), systemImage: "calendar.badge.clock")
                            }
                            .tint(Color.accentColor)
                            if let effectiveToday, autoHoliday {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(effectiveToday.previewColors.1)
                                        .frame(width: 8, height: 8)
                                        .accessibilityHidden(true)
                                    Text(effectiveToday.title)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            ForEach(filteredFestivals) { choice in
                                themeRow(choice, todayHoliday: effectiveToday)
                            }
                        } label: {
                            HStack {
                                Label(L10n.text("全球节日主题"), systemImage: "sparkles")
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                if let effectiveToday, autoHoliday {
                                    Text(effectiveToday.title)
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.accentColor.opacity(0.16), in: Capsule())
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: L10n.text("搜索配色"))
            .navigationTitle(L10n.text("主题"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
            .onAppear {
                if selection.isFestival { holidayExpanded = true }
            }
        }
    }

    @ViewBuilder
    private func themeRow(_ choice: ThemeChoice, todayHoliday: ThemeChoice?) -> some View {
        let isSelected = selection == choice
            || (selection == .system && autoHoliday && todayHoliday == choice)
        Button {
            selection = choice
            dismiss()
        } label: {
            HStack(spacing: 12) {
                let colors = choice.previewColors
                Group {
                    if choice == .christmas {
                        Circle()
                            .fill(AngularGradient(
                                colors: [Color(hex: 0xc92030), Color(hex: 0xf4c85b), Color(hex: 0x1b7f4d), Color(hex: 0xc92030)],
                                center: .center
                            ))
                    } else {
                        Circle()
                            .fill(LinearGradient(colors: [colors.0, colors.1],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
                .frame(width: 24, height: 24)
                .overlay {
                    Circle().strokeBorder(
                        choice.isFestival ? colors.1.opacity(0.65) : Color.secondary.opacity(0.35),
                        lineWidth: 0.8
                    )
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.title)
                        .foregroundStyle(.primary)
                    if choice == .system, let todayHoliday, autoHoliday {
                        Text(todayHoliday.title)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else if let scheme = choice.scheme, !choice.isFestival {
                        Text(L10n.text(scheme == .light ? "浅色" : "深色"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.title)
        .accessibilityValue(L10n.text(choice.scheme.map { $0 == .light ? "浅色" : "深色" } ?? "跟随系统"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 语言选择器顶部自动跟随选项模式。
enum LanguagePickerAutoOption {
    /// App 全局语言：提供「跟随系统」选项。
    case system
    /// 分享卡等子场景：提供「跟随 App」选项。
    case followApp
    /// 仅显示具体语种列表。
    case none
}

/// 带搜索栏的全球多语言选择器弹窗（支持置顶自动跟随项与中/英/原名/代码检索）。
struct SearchableLanguagePickerView: View {
    @Binding var selection: String
    var autoOption: LanguagePickerAutoOption = .system
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private static let searchHints: [String: String] = [
        "zh-Hans": "simplified chinese 汉语 中文 cn",
        "zh-Hant": "traditional chinese 繁体 中文 tw hk",
        "en": "english 英文 英语 us uk",
        "ja": "japanese 日文 日语 jp",
        "ko": "korean 韩文 韩语 朝鲜语 kr",
        "fr": "french 法文 法语",
        "de": "german 德文 德语",
        "es": "spanish 西班牙文 西班牙语",
        "pt-BR": "portuguese 葡萄牙文 葡萄牙语 brazil",
        "ru": "russian 俄文 俄语",
        "ar": "arabic 阿拉伯文 阿拉伯语"
    ]

    private var autoEntry: (code: String, title: String, subtitle: String, keywords: String)? {
        switch autoOption {
        case .system:
            let resolvedCode = L10n.systemLanguage
            let resolvedLabel = L10n.displayName(for: resolvedCode)
            return (
                code: L10n.systemLanguageCode,
                title: L10n.text("跟随系统"),
                subtitle: resolvedLabel,
                keywords: "system auto default 跟随系统 跟随设备 默认 自动 \(resolvedLabel) \(resolvedCode)"
            )
        case .followApp:
            let resolvedCode = L10n.language
            let resolvedLabel = L10n.displayName(for: resolvedCode)
            return (
                code: L10n.followAppLanguageCode,
                title: L10n.text("跟随 App"),
                subtitle: resolvedLabel,
                keywords: "app follow match auto default 跟随 app 跟随应用 默认 自动 \(resolvedLabel) \(resolvedCode)"
            )
        case .none:
            return nil
        }
    }

    private var visibleAutoEntry: (code: String, title: String, subtitle: String, keywords: String)? {
        guard let entry = autoEntry else { return nil }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return entry }
        let matched = entry.title.localizedCaseInsensitiveContains(trimmed)
            || entry.subtitle.localizedCaseInsensitiveContains(trimmed)
            || entry.keywords.localizedCaseInsensitiveContains(trimmed)
        return matched ? entry : nil
    }

    private var filteredLanguages: [(code: String, label: String)] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return L10n.languages }
        return L10n.languages.filter { item in
            item.label.localizedCaseInsensitiveContains(trimmed)
                || item.code.localizedCaseInsensitiveContains(trimmed)
                || (Self.searchHints[item.code]?.localizedCaseInsensitiveContains(trimmed) == true)
        }
    }

    private func isAutoSelected(_ code: String) -> Bool {
        if code == L10n.systemLanguageCode {
            return selection.isEmpty || selection == L10n.systemLanguageCode
        }
        return selection == code
    }

    var body: some View {
        NavigationStack {
            List {
                if let entry = visibleAutoEntry {
                    let selected = isAutoSelected(entry.code)
                    Section {
                        Button {
                            selection = entry.code
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.title)
                                        .foregroundStyle(.primary)
                                    Text(entry.subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.accentColor)
                                        .accessibilityHidden(true)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(entry.title)
                        .accessibilityValue(entry.subtitle)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }

                if !filteredLanguages.isEmpty {
                    Section {
                        ForEach(filteredLanguages, id: \.code) { language in
                            Button {
                                selection = language.code
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(language.label)
                                            .foregroundStyle(.primary)
                                        Text(language.code)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if selection == language.code {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.accentColor)
                                            .accessibilityHidden(true)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(language.label)
                            .accessibilityValue(language.code)
                            .accessibilityAddTraits(selection == language.code ? .isSelected : [])
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: L10n.text("搜索语言"))
            .navigationTitle(L10n.text("语言"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
        }
    }
}
