import SwiftUI
import PhotosUI

/// 多图上传（对应 uni.chooseImage + uploadFile）：
/// 选中图片后逐张上传到 OSS，urls 里保存可直接提交给服务端的地址。
@MainActor
final class ImagePickerModel: ObservableObject {
    @Published var urls: [String] = []
    @Published var uploading = false
    let max: Int

    init(max: Int = 9) {
        self.max = max
    }

    func handle(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        let remain = Swift.max(0, max - urls.count)
        let picked = Array(items.prefix(remain))
        Task {
            uploading = true
            for (index, item) in picked.enumerated() {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    await upload(data: data, index: index)
                }
            }
            uploading = false
        }
    }

    private func upload(data: Data, index: Int) async {
        let name = "\(Int(Date().timeIntervalSince1970 * 1000))\(index).jpg"
        do {
            let res = try await Api.getOss(name)
            let url = asJO(res)?.str("url") ?? ""
            if !url.isEmpty {
                let ok = await Http.putBinary(url, data)
                if ok {
                    let clean = url.components(separatedBy: "?").first ?? url
                    urls.append(clean)
                } else {
                    toast("图片上传失败")
                }
            } else {
                toast("图片上传失败")
            }
        } catch {
            toast(error.apiMessage)
        }
    }

    func remove(_ index: Int) {
        if urls.indices.contains(index) { urls.remove(at: index) }
    }
}

/// 已选图片横排展示 + 添加按钮
struct ImageGrid: View {
    @ObservedObject var picker: ImagePickerModel
    @State private var selection: [PhotosPickerItem] = []

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(picker.urls.enumerated()), id: \.offset) { index, url in
                    ZStack(alignment: .topTrailing) {
                        NetImage(url)
                            .frame(width: 72, height: 72)
                            .cornerRadius(8)
                            .clipped()
                        Button(action: { picker.remove(index) }) {
                            Text("×").font(.system(size: 11)).foregroundColor(.white)
                                .frame(width: 18, height: 18)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Circle())
                        }.buttonStyle(.plain)
                    }
                }
                if picker.urls.count < picker.max {
                    PhotosPicker(selection: $selection, maxSelectionCount: picker.max - picker.urls.count, matching: .images) {
                        ZStack {
                            if picker.uploading {
                                ProgressView().scaleEffect(0.7)
                            } else {
                                Text("+").font(.system(size: 22)).foregroundColor(Color(hex: 0xFFB0B4BE))
                            }
                        }
                        .frame(width: 72, height: 72)
                        .background(Color(hex: 0xFFF5F6FA))
                        .cornerRadius(8)
                    }
                    .onChange(of: selection) { items in
                        if !items.isEmpty {
                            picker.handle(items)
                            selection = []
                        }
                    }
                }
            }
        }
    }
}