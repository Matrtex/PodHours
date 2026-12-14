// 年度回顾 1080×1920 50fps 竖屏 MP4 离线渲染与相册导出服务。

import AVFoundation
import CoreGraphics
import CoreVideo
import Photos
import SwiftUI
import UIKit

struct AnnualVideoSlide: Sendable {
    let badge: String
    let title: String
    let numericPrefix: String
    let numericTarget: Double
    let numericSuffix: String
    let secondaryValue: String
    let lines: [String]
    let topColorRGB: (CGFloat, CGFloat, CGFloat)
    let bottomColorRGB: (CGFloat, CGFloat, CGFloat)
    let accentRGB: (CGFloat, CGFloat, CGFloat)
}

@MainActor
final class AnnualVideoExportManager: ObservableObject {
    static let shared = AnnualVideoExportManager()

    @Published private(set) var isExporting = false
    @Published private(set) var progress: Double = 0
    @Published var notice: String?

    private init() {}

    /// 启动后台导出任务；用户切回 App 其它页面时渲染与保存仍会继续完成。
    func exportVideo(year: Int, slides: [AnnualVideoSlide]) {
        guard !isExporting, !slides.isEmpty else { return }
        isExporting = true
        progress = 0.02
        notice = nil

        Task {
            let access = await AppPermissions.requestPhotoAccess()
            guard access == .authorized || access == .limited else {
                isExporting = false
                notice = L10n.text("未获准添加视频到相册。请在系统设置中允许后重试。")
                return
            }

            do {
                let outputURL = try await renderMP4(year: year, slides: slides) { value in
                    Task { @MainActor in
                        self.progress = value
                    }
                }
                defer { try? FileManager.default.removeItem(at: outputURL) }

                try await PHPhotoLibrary.shared().performChanges {
                    let request = PHAssetCreationRequest.forAsset()
                    request.addResource(with: .video, fileURL: outputURL, options: nil)
                }
                progress = 1.0
                isExporting = false
                notice = L10n.text("年度回顾视频（1080×1920 · 50fps）已保存到相册。")
            } catch {
                isExporting = false
                notice = L10n.format("视频导出失败：%@", error.localizedDescription)
            }
        }
    }

    private nonisolated func renderMP4(year: Int, slides: [AnnualVideoSlide],
                                       onProgress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            let width = 1080
            let height = 1920
            let fps: Int32 = 50
            let framesPerSlide = 120 // 每页 2.4 秒
            let totalFrames = slides.count * framesPerSlide

            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("PodsStats-\(year)-\(UUID().uuidString).mp4")
            try? FileManager.default.removeItem(at: tempURL)

            let writer = try AVAssetWriter(outputURL: tempURL, fileType: .mp4)
            let settings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: width,
                AVVideoHeightKey: height,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: 8_500_000,
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
                ]
            ]
            let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
            input.expectsMediaDataInRealTime = false

            let attrs: [String: Any] = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
                kCVPixelBufferCGImageCompatibilityKey as String: true,
                kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
            ]
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: attrs)
            guard writer.canAdd(input) else {
                throw NSError(domain: "AnnualVideoExporter", code: 1, userInfo: [NSLocalizedDescriptionKey: "无法初始化视频写入器"])
            }
            writer.add(input)
            writer.startWriting()
            writer.startSession(atSourceTime: .zero)

            let colorSpace = CGColorSpaceCreateDeviceRGB()
            guard let pool = adaptor.pixelBufferPool else {
                throw NSError(domain: "AnnualVideoExporter", code: 2, userInfo: [NSLocalizedDescriptionKey: "像素缓冲池不可用"])
            }

            for frameIndex in 0..<totalFrames {
                while !input.isReadyForMoreMediaData {
                    try await Task.sleep(nanoseconds: 5_000_000)
                }
                let slideIdx = min(slides.count - 1, frameIndex / framesPerSlide)
                let localFrame = frameIndex % framesPerSlide
                let localProgress = Double(localFrame) / Double(framesPerSlide - 1)
                let isLogoTransition = (slideIdx == slides.count - 1) && localFrame < 22

                var bufferOut: CVPixelBuffer?
                let status = CVPixelBufferPoolCreatePixelBuffer(nil, pool, &bufferOut)
                guard status == kCVReturnSuccess, let pixelBuffer = bufferOut else {
                    throw NSError(domain: "AnnualVideoExporter", code: 3, userInfo: [NSLocalizedDescriptionKey: "帧缓冲分配失败"])
                }

                CVPixelBufferLockBaseAddress(pixelBuffer, [])
                if let base = CVPixelBufferGetBaseAddress(pixelBuffer),
                   let ctx = CGContext(
                    data: base,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
                    space: colorSpace,
                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
                   ) {
                    // 翻转坐标系为从上到下，便于排版绘制。
                    ctx.translateBy(x: 0, y: CGFloat(height))
                    ctx.scaleBy(x: 1, y: -1)
                    Self.drawFrame(
                        in: ctx,
                        width: CGFloat(width),
                        height: CGFloat(height),
                        year: year,
                        slide: slides[slideIdx],
                        slideIndex: slideIdx,
                        slideCount: slides.count,
                        localProgress: localProgress,
                        globalPhase: Double(frameIndex) / Double(totalFrames),
                        isLogoTransition: isLogoTransition
                    )
                }
                CVPixelBufferUnlockBaseAddress(pixelBuffer, [])

                let time = CMTime(value: CMTimeValue(frameIndex), timescale: fps)
                if !adaptor.append(pixelBuffer, withPresentationTime: time) {
                    throw writer.error ?? NSError(domain: "AnnualVideoExporter", code: 4, userInfo: [NSLocalizedDescriptionKey: "写入视频帧失败"])
                }
                if frameIndex % 10 == 0 {
                    onProgress(min(0.95, Double(frameIndex + 1) / Double(totalFrames) * 0.95))
                }
            }

            input.markAsFinished()
            await writer.finishWriting()
            if writer.status != .completed {
                throw writer.error ?? NSError(domain: "AnnualVideoExporter", code: 5, userInfo: [NSLocalizedDescriptionKey: "封装视频文件失败"])
            }
            return tempURL
        }.value
    }

    private nonisolated static func drawFrame(in ctx: CGContext, width: CGFloat, height: CGFloat,
                                            year: Int, slide: AnnualVideoSlide, slideIndex: Int, slideCount: Int,
                                            localProgress: Double, globalPhase: Double, isLogoTransition: Bool) {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let top = CGColor(colorSpace: colorSpace, components: [slide.topColorRGB.0, slide.topColorRGB.1, slide.topColorRGB.2, 1])!
        let bot = CGColor(colorSpace: colorSpace, components: [slide.bottomColorRGB.0, slide.bottomColorRGB.1, slide.bottomColorRGB.2, 1])!
        let acc = CGColor(colorSpace: colorSpace, components: [slide.accentRGB.0, slide.accentRGB.1, slide.accentRGB.2, 0.36])!
        let clear = CGColor(colorSpace: colorSpace, components: [slide.accentRGB.0, slide.accentRGB.1, slide.accentRGB.2, 0])!

        // 1. 极光流彩动态渐变底色
        if let grad = CGGradient(colorsSpace: colorSpace, colors: [top, bot] as CFArray, locations: [0, 1]) {
            ctx.drawLinearGradient(grad, start: .zero, end: CGPoint(x: width, y: height), options: [])
        }
        let driftX = width * (0.28 + 0.44 * CGFloat(0.5 + 0.5 * sin(globalPhase * 2 * Double.pi + Double(slideIndex))))
        let driftY = height * (0.22 + 0.25 * CGFloat(0.5 + 0.5 * cos(globalPhase * 2 * Double.pi)))
        if let radial = CGGradient(colorsSpace: colorSpace, colors: [acc, clear] as CFArray, locations: [0, 1]) {
            ctx.drawRadialGradient(radial, startCenter: CGPoint(x: driftX, y: driftY), startRadius: 40,
                                   endCenter: CGPoint(x: driftX, y: driftY), endRadius: 680, options: [])
        }

        // 2. 入场与离场缓动透明度 + 位移
        let enterT = min(1.0, localProgress / 0.22)
        let exitT = localProgress > 0.86 ? max(0.0, 1.0 - (localProgress - 0.86) / 0.14) : 1.0
        let easedEnter = 1.0 - pow(1.0 - enterT, 3)
        let alpha = CGFloat(easedEnter * exitT)
        let offsetY = CGFloat((1.0 - easedEnter) * 46)

        // 3. 标志转场光环（最后两页之间）
        if isLogoTransition {
            let pulse = CGFloat(localProgress / 0.20)
            ctx.saveGState()
            ctx.setStrokeColor(red: slide.accentRGB.0, green: slide.accentRGB.1, blue: slide.accentRGB.2, alpha: max(0, 0.65 - pulse * 0.5))
            ctx.setLineWidth(6)
            let radius = 140 + pulse * 260
            ctx.strokeEllipse(in: CGRect(x: width / 2 - radius, y: height / 2 - radius, width: radius * 2, height: radius * 2))
            ctx.restoreGState()
        }

        // 4. 液态玻璃边框卡片
        ctx.saveGState()
        ctx.setAlpha(alpha)
        let cardRect = CGRect(x: 84, y: 210 + offsetY, width: width - 168, height: height - 420)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 56, cornerHeight: 56, transform: nil)
        ctx.addPath(cardPath)
        ctx.setFillColor(red: 1, green: 1, blue: 1, alpha: 0.08)
        ctx.fillPath()
        ctx.addPath(cardPath)
        ctx.setStrokeColor(red: 1, green: 1, blue: 1, alpha: 0.22)
        ctx.setLineWidth(2.5)
        ctx.strokePath()

        // 5. 文本排版（使用 UIGraphicsPushContext 以便 NSAttributedString 正确支持中文与圆角字体）
        UIGraphicsPushContext(ctx)
        let accentUIColor = UIColor(red: slide.accentRGB.0, green: slide.accentRGB.1, blue: slide.accentRGB.2, alpha: 1)
        let whiteColor = UIColor.white
        let mutedColor = UIColor.white.withAlphaComponent(0.76)

        drawText("PodHours · \(year)", in: CGRect(x: 140, y: 280 + offsetY, width: width - 280, height: 54),
                 font: .systemFont(ofSize: 34, weight: .bold), color: accentUIColor)
        drawText(slide.badge, in: CGRect(x: 140, y: 360 + offsetY, width: width - 280, height: 50),
                 font: .systemFont(ofSize: 32, weight: .semibold), color: mutedColor)
        drawText(slide.title, in: CGRect(x: 140, y: 430 + offsetY, width: width - 280, height: 140),
                 font: .systemFont(ofSize: 64, weight: .heavy), color: whiteColor)

        // 数字滚动动画（前 55% 帧区间从 0 滚动到目标值）
        let rollProgress = min(1.0, localProgress / 0.55)
        let easedRoll = 1.0 - pow(1.0 - rollProgress, 3)
        let currentNumber = slide.numericTarget * easedRoll
        let formattedNum = slide.numericTarget >= 10
            ? String(format: "%.0f", currentNumber)
            : String(format: "%.1f", currentNumber)
        let heroLine = slide.numericTarget > 0
            ? "\(slide.numericPrefix)\(formattedNum)\(slide.numericSuffix)"
            : slide.secondaryValue

        drawText(heroLine, in: CGRect(x: 140, y: 640 + offsetY, width: width - 280, height: 170),
                 font: .monospacedDigitSystemFont(ofSize: 108, weight: .heavy), color: accentUIColor)

        if !slide.secondaryValue.isEmpty && slide.numericTarget > 0 {
            drawText(slide.secondaryValue, in: CGRect(x: 140, y: 820 + offsetY, width: width - 280, height: 70),
                     font: .systemFont(ofSize: 40, weight: .semibold), color: whiteColor)
        }

        var lineY = 960 + offsetY
        for line in slide.lines.prefix(5) {
            drawText("•  \(line)", in: CGRect(x: 140, y: lineY, width: width - 280, height: 76),
                     font: .systemFont(ofSize: 36, weight: .medium), color: mutedColor)
            lineY += 94
        }

        drawText("\(slideIndex + 1) / \(slideCount)   ·   podhours.daipai.dev",
                 in: CGRect(x: 140, y: height - 300, width: width - 280, height: 48),
                 font: .systemFont(ofSize: 28, weight: .medium), color: mutedColor.withAlphaComponent(0.65))
        UIGraphicsPopContext()
        ctx.restoreGState()
    }

    private nonisolated static func drawText(_ text: String, in rect: CGRect, font: UIFont, color: UIColor) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ]
        (text as NSString).draw(in: rect, withAttributes: attrs)
    }
}
