// 基于 Apple Vision 前景分割的本机智能设备抠图与裁剪编辑器。

import CoreImage
import PhotosUI
import SwiftUI
import UIKit
import Vision

/// 设备自定义图片编辑器（支持浅/深色背景切换、Apple Vision 本地一键抠图、裁剪比例、双指缩放与滑动偏移，图像仅存本机）。
struct DevicePhotoEditorView: View {
    let deviceID: String
    let fallbackSymbol: String
    let initialPhoto: UIImage?
    let onSaved: (UIImage) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selection: PhotosPickerItem?
    @State private var sourceImage: UIImage?
    @State private var unmaskedImage: UIImage?
    @State private var previewDarkBackground = true
    @State private var aspectRatio = AspectMode.square
    @State private var scale: CGFloat = 1.0
    @State private var committedScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var committedOffset: CGSize = .zero
    @State private var removingBackground = false
    @State private var backgroundRemoved = false
    @State private var saving = false
    @State private var errorMessage: String?

    private enum AspectMode: String, CaseIterable, Identifiable {
        case square = "1:1"
        case wide = "4:3"
        var id: Self { self }
        var ratio: CGFloat { self == .square ? 1.0 : 4.0 / 3.0 }
    }

    var body: some View {
        NavigationStack {
            ListeningPage {
                VStack(spacing: 16) {
                    previewCanvas

                    HStack(spacing: 12) {
                        Picker("", selection: $previewDarkBackground) {
                            Text(L10n.text("浅色")).tag(false)
                            Text(L10n.text("深色")).tag(true)
                        }
                        .listeningSegmentedPicker()

                        Picker("", selection: $aspectRatio) {
                            ForEach(AspectMode.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .listeningSegmentedPicker()
                    }

                    HStack(spacing: 10) {
                        PhotosPicker(selection: $selection, matching: .images) {
                            Label(L10n.text("选择图片"), systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .listeningActionStyle(prominent: true)

                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                scale = 1.0
                                committedScale = 1.0
                                offset = .zero
                                committedOffset = .zero
                            }
                        } label: {
                            Label(L10n.text("重置"), systemImage: "arrow.counterclockwise")
                                .frame(maxWidth: .infinity)
                        }
                        .listeningActionStyle()
                    }

                    if #available(iOS 17.0, *), sourceImage != nil {
                        Button {
                            if backgroundRemoved, let original = unmaskedImage {
                                sourceImage = original
                                backgroundRemoved = false
                            } else {
                                Task { await runLocalSubjectCutout() }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if removingBackground {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Image(systemName: backgroundRemoved ? "arrow.uturn.backward" : "wand.and.stars")
                                }
                                Text(L10n.text(backgroundRemoved ? "恢复原图" : "本机智能抠图（去背景）"))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .listeningActionStyle()
                        .disabled(removingBackground)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label(L10n.text("位置与大小"), systemImage: "arrow.up.left.and.arrow.down.right")
                                .font(.caption.weight(.semibold))
                            Spacer()
                            Text(String(format: "%.2f×", scale))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                        Slider(value: $scale, in: 0.6...3.0, step: 0.02) { editing in
                            if !editing { committedScale = scale }
                        }
                        .tint(ListeningTheme.accent)
                    }
                    .listeningPanel(padding: 14, cornerRadius: 18)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.text("双指缩放、单指拖动；双击预览可重置。"))
                        Label(L10n.text("图片只保存在本机，不会上传，也不会上传到任何图片 AI 服务。请只使用你有权使用的照片。"),
                              systemImage: "lock.shield")
                    }
                    .font(.caption2)
                    .foregroundStyle(ListeningTheme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle(L10n.text("编辑设备图片"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                        .accessibilityLabel(L10n.text("取消"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { saveEditedImage() } label: { Image(systemName: "checkmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32, prominent: true))
                        .disabled(sourceImage == nil || saving)
                        .accessibilityLabel(L10n.text("完成"))
                }
            }
        }
        .onAppear {
            if sourceImage == nil { sourceImage = initialPhoto }
        }
        .task(id: selection) {
            guard let selection else { return }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self),
                      let uiImage = UIImage(data: data) else {
                    errorMessage = L10n.text("无法读取所选照片")
                    return
                }
                sourceImage = uiImage
                unmaskedImage = uiImage
                backgroundRemoved = false
                scale = 1.0
                committedScale = 1.0
                offset = .zero
                committedOffset = .zero
            } catch {
                errorMessage = error.localizedDescription
            }
        }
        .alert(errorMessage ?? "", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button(L10n.text("关闭"), role: .cancel) {}
        }
    }

    @available(iOS 17.0, *)
    @MainActor
    private func runLocalSubjectCutout() async {
        guard let target = unmaskedImage ?? sourceImage, let cgImage = target.cgImage else { return }
        removingBackground = true
        defer { removingBackground = false }
        let orientation = CGImagePropertyOrientation(target.imageOrientation)
        let cutout: UIImage? = await Task.detached(priority: .userInitiated) {
            let request = VNGenerateForegroundInstanceMaskRequest()
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            do {
                try handler.perform([request])
                guard let result = request.results?.first, !result.allInstances.isEmpty else { return nil }
                let maskedBuffer = try result.generateMaskedImage(
                    ofInstances: result.allInstances,
                    from: handler,
                    croppedToInstancesExtent: true
                )
                let ciImage = CIImage(cvPixelBuffer: maskedBuffer)
                let ciContext = CIContext()
                guard let outCG = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return nil }
                return UIImage(cgImage: outCG)
            } catch {
                return nil
            }
        }.value

        if let cutout {
            sourceImage = cutout
            backgroundRemoved = true
            DiagnosticsLogger.shared.record(.info, category: "VisionCutout", "本机主体抠图成功")
        } else {
            errorMessage = L10n.text("未能识别耳机主体，可直接缩放裁剪或使用透明底图。")
        }
    }

    private var previewCanvas: some View {
        let canvasHeight: CGFloat = aspectRatio == .square ? 280 : 210
        let canvasWidth: CGFloat = 280
        return ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(previewDarkBackground ? Color(white: 0.08) : Color(white: 0.94))
            if let img = sourceImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .offset(offset)
                    .gesture(
                        SimultaneousGesture(
                            DragGesture()
                                .onChanged { value in
                                    offset = CGSize(width: committedOffset.width + value.translation.width,
                                                    height: committedOffset.height + value.translation.height)
                                }
                                .onEnded { _ in committedOffset = offset },
                            MagnificationGesture()
                                .onChanged { mag in
                                    scale = max(0.6, min(3.0, committedScale * mag))
                                }
                                .onEnded { _ in committedScale = scale }
                        )
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                            scale = 1.0
                            committedScale = 1.0
                            offset = .zero
                            committedOffset = .zero
                        }
                    }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: fallbackSymbol)
                        .font(.system(size: 56))
                        .foregroundStyle(previewDarkBackground ? Color.white.opacity(0.55) : Color.black.opacity(0.45))
                    Text(L10n.text("选择一张你自己的耳机照片"))
                        .font(.footnote)
                        .foregroundStyle(previewDarkBackground ? Color.white.opacity(0.65) : Color.black.opacity(0.55))
                }
            }
        }
        .frame(width: canvasWidth, height: canvasHeight)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(ListeningTheme.border.opacity(0.6), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
    }

    @MainActor
    private func saveEditedImage() {
        guard let sourceImage else { return }
        saving = true
        defer { saving = false }
        let renderWidth: CGFloat = 280
        let renderHeight: CGFloat = aspectRatio == .square ? 280 : 210
        let content = ZStack {
            Color.clear
            Image(uiImage: sourceImage)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
                .offset(offset)
        }
        .frame(width: renderWidth, height: renderHeight)
        .clipped()

        let renderer = ImageRenderer(content: content)
        renderer.scale = 3.0
        guard let rendered = renderer.uiImage,
              let data = rendered.pngData() ?? rendered.jpegData(compressionQuality: 0.88) else {
            errorMessage = L10n.text("无法生成图片")
            return
        }
        do {
            try data.write(to: HeadphonePhotoStore.url(for: deviceID, createDirectory: true),
                           options: [.atomic, .completeFileProtection])
            onSaved(rendered)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
