// 跨 Apple 端统一反馈链接构造与环境诊断摘要。

import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// 与 .github/ISSUE_TEMPLATE/feedback.yml 对应的意见反馈分类。
enum FeedbackCategory: String, CaseIterable, Identifiable {
    case bug
    case feature
    case catalog
    case ui

    var id: Self { self }

    var localizedTitle: String {
        switch self {
        case .bug: return L10n.text("问题报错 (Bug)")
        case .feature: return L10n.text("功能建议")
        case .catalog: return L10n.text("设备型号缺失 / 识别错误")
        case .ui: return L10n.text("界面与体验优化")
        }
    }

    /// 精确匹配 GitHub Issue 表单 dropdown 选项原文。
    var templateOption: String {
        switch self {
        case .bug: return "问题报错 (Bug) / Bug Report"
        case .feature: return "功能建议 / Feature Request"
        case .catalog: return "设备型号缺失 / 识别错误 (Device Catalog)"
        case .ui: return "界面与体验优化 / UI & UX Polish"
        }
    }

    var titlePrefix: String {
        switch self {
        case .bug: return "[Bug / 问题报错] "
        case .feature: return "[Feature / 功能建议] "
        case .catalog: return "[Device / 设备目录] "
        case .ui: return "[UI / 界面优化] "
        }
    }
}

/// 跨 Apple 平台（iOS / iPadOS / macOS / visionOS）共用的 GitHub Issue 反馈构造器与环境采集工具。
enum FeedbackHelper {
    static let issueBrowseURL = URL(string: "https://github.com/Matrtex/PodHours-PodsStats/issues")!
    static let defaultNewIssueURL = URL(string: "https://github.com/Matrtex/PodHours-PodsStats/issues/new?template=feedback.yml")!
    private static let maxBodyParamLength = 2400

    static func environmentSummary() -> String {
        let ver = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
        let osDescription: String
        #if os(visionOS)
        osDescription = "visionOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
        #elseif canImport(UIKit)
        osDescription = "\(UIDevice.current.model) · \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        #else
        osDescription = "macOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
        #endif
        return "PodsStats \(ver) (\(build)) · \(osDescription) · \(L10n.language)"
    }

    static func buildIssueURL(
        category: FeedbackCategory,
        subject: String,
        detail: String,
        environment: String,
        diagnosticsExcerpt: String? = nil
    ) -> URL {
        let cleanSubject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = cleanSubject.isEmpty ? category.titlePrefix : "\(category.titlePrefix)\(cleanSubject)"

        var body = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        if let diagnosticsExcerpt, !diagnosticsExcerpt.isEmpty {
            body = body.isEmpty ? diagnosticsExcerpt : "\(body)\n\n\(diagnosticsExcerpt)"
        }
        if body.count > maxBodyParamLength {
            body = String(body.prefix(maxBodyParamLength - 28)) + "\n…（已按链接长度限制截断）"
        }

        var components = URLComponents(string: "https://github.com/Matrtex/PodHours-PodsStats/issues/new")!
        components.queryItems = [
            URLQueryItem(name: "template", value: "feedback.yml"),
            URLQueryItem(name: "title", value: title),
            URLQueryItem(name: "kind", value: category.templateOption),
            URLQueryItem(name: "environment", value: environment),
            URLQueryItem(name: "feedback", value: body),
        ]
        return components.url ?? defaultNewIssueURL
    }

    static func buildMarkdownCopy(
        category: FeedbackCategory,
        subject: String,
        detail: String,
        environment: String,
        diagnosticsExcerpt: String? = nil
    ) -> String {
        let cleanSubject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        let header = cleanSubject.isEmpty ? "### \(category.templateOption)" : "### \(category.templateOption): \(cleanSubject)"
        var lines = [
            header,
            "- Environment: \(environment)",
            "",
            detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "（请填写具体现象或建议）"
                : detail.trimmingCharacters(in: .whitespacesAndNewlines),
        ]
        if let diagnosticsExcerpt, !diagnosticsExcerpt.isEmpty {
            lines.append("")
            lines.append(diagnosticsExcerpt)
        }
        return lines.joined(separator: "\n")
    }

    static func copyToClipboard(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}
