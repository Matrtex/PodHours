import ImageIO
import PhotosUI
import SwiftUI
import UIKit

struct FeedbackView: View {
    @State private var photos: [PhotosPickerItem] = []
    @State private var previews: [ReportImage] = []
    @State private var photoErrors = false

    var body: some View {
        ListeningPage {
            Text(L10n.text("先预览截图并遮盖个人信息，再到 GitHub 提交反馈。"))
                .font(.subheadline).foregroundStyle(ListeningTheme.secondary)
            PhotosPicker(selection: $photos, maxSelectionCount: 6, matching: .images) {
                Label(L10n.text("选择反馈截图"), systemImage: "photo.on.rectangle")
            }
            .listeningActionStyle()
            if !previews.isEmpty {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                    ForEach(Array(previews.enumerated()), id: \.offset) { index, item in
                        if let image = UIImage(data: item.data) {
                            ShareLink(item: item, preview: SharePreview(L10n.text("反馈截图"), image: Image(uiImage: image))) {
                                Image(uiImage: image).resizable().scaledToFit()
                                    .frame(height: 100)
                                    .frame(maxWidth: .infinity)
                                    .background(ListeningTheme.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .accessibilityLabel(L10n.format("反馈截图 %lld", Int64(index + 1)))
                        }
                    }
                }
            }
            if photoErrors {
                Text(L10n.text("部分截图无法读取。")).foregroundStyle(ListeningTheme.warning)
            }
            Link(destination: URL(string: "https://github.com/Matrtex/PodHours/issues/new?template=feedback.yml")!) {
                Label(L10n.text("在 GitHub 提交反馈"), systemImage: "arrow.up.right")
            }
        }
        .navigationTitle(L10n.text("意见反馈"))
        .task(id: photos) {
            var loaded: [ReportImage] = []
            photoErrors = false
            for photo in photos {
                do {
                    try Task.checkCancellation()
                    guard let data = try await photo.loadTransferable(type: Data.self),
                          let source = CGImageSourceCreateWithData(data as CFData, nil),
                          let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                            kCGImageSourceCreateThumbnailFromImageAlways: true,
                            kCGImageSourceCreateThumbnailWithTransform: true,
                            kCGImageSourceThumbnailMaxPixelSize: 960
                          ] as CFDictionary),
                          let png = UIImage(cgImage: thumbnail).pngData() else {
                        photoErrors = true
                        continue
                    }
                    loaded.append(ReportImage(data: png))
                } catch is CancellationError {
                    return
                } catch {
                    photoErrors = true
                }
            }
            if !Task.isCancelled { previews = loaded }
        }
    }
}
