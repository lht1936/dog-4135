import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var selectedImages: [URL] = []
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            
            Divider()
            
            if selectedImages.isEmpty {
                emptyStateView
            } else {
                imageListView
            }
            
            Divider()
            
            bottomBar
        }

        .alert("错误", isPresented: $showingError) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    private var headerView: some View {
        HStack {
            Image(systemName: "doc.richtext")
                .font(.title)
                .foregroundColor(.accentColor)
            
            Text("图片转PDF")
                .font(.title)
                .fontWeight(.bold)
            
            Spacer()
            
            Button(action: selectImages) {
                HStack {
                    Image(systemName: "photo.on.rectangle.angled")
                    Text("选择图片")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.stack")
                .font(.system(size: 80))
                .foregroundColor(.secondary.opacity(0.5))
            
            Text("还没有选择图片")
                .font(.title)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
            
            Text("点击上方\"选择图片\"按钮或拖拽图片到此区域")
                .font(.body)
                .foregroundColor(.secondary)
            
            Button(action: selectImages) {
                HStack {
                    Image(systemName: "plus")
                    Text("添加图片")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .textBackgroundColor))
        .onDrop(of: [.image, .fileURL], delegate: ImageDropDelegate(selectedImages: $selectedImages))
    }
    
    private var imageListView: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 20)
            ], spacing: 20) {
                ForEach(Array(selectedImages.enumerated()), id: \.element) { index, imageURL in
                    ImageThumbnailView(
                        imageURL: imageURL,
                        index: index,
                        onRemove: {
                            selectedImages.remove(at: index)
                        },
                        onMoveUp: index > 0 ? {
                            selectedImages.move(fromOffsets: IndexSet(integer: index), toOffset: index - 1)
                        } : nil,
                        onMoveDown: index < selectedImages.count - 1 ? {
                            selectedImages.move(fromOffsets: IndexSet(integer: index), toOffset: index + 2)
                        } : nil
                    )
                }
            }
            .padding()
        }
        .background(Color(nsColor: .textBackgroundColor))
        .onDrop(of: [.image, .fileURL], delegate: ImageDropDelegate(selectedImages: $selectedImages))
    }
    
    private var bottomBar: some View {
        HStack {
            Text("\(selectedImages.count) 张图片已选择")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            if !selectedImages.isEmpty {
                Button(action: {
                    selectedImages.removeAll()
                }) {
                    HStack {
                        Image(systemName: "trash")
                        Text("清空所有")
                    }
                    .foregroundColor(.red)
                }
                .buttonStyle(.plain)
                .padding(.trailing, 16)
                
                Button(action: exportPDF) {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                        Text("导出PDF")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
    
    private func selectImages() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.image]
        
        if panel.runModal() == .OK {
            selectedImages.append(contentsOf: panel.urls)
        }
    }
    
    private func exportPDF() {
        guard !selectedImages.isEmpty else {
            errorMessage = "请先选择至少一张图片"
            showingError = true
            return
        }
        
        let savePanel = NSSavePanel()
        savePanel.canCreateDirectories = true
        savePanel.nameFieldStringValue = "merged.pdf"
        savePanel.allowedContentTypes = [.pdf]
        
        if savePanel.runModal() == .OK, let targetURL = savePanel.url {
            do {
                try PDFGenerator.shared.generatePDF(from: selectedImages, to: targetURL)
                print("PDF已保存到: \(targetURL.path)")
            } catch {
                errorMessage = "导出PDF失败: \(error.localizedDescription)"
                showingError = true
            }
        }
    }
}

struct ImageThumbnailView: View {
    let imageURL: URL
    let index: Int
    let onRemove: () -> Void
    let onMoveUp: (() -> Void)?
    let onMoveDown: (() -> Void)?
    
    @State private var image: NSImage?
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .frame(height: 150)
                    .overlay(
                        Group {
                            if let image = image {
                                Image(nsImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .padding(8)
                            } else {
                                ProgressView()
                            }
                        }
                    )
                    .clipped()
                
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                        .background(Color.red.opacity(0.8))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .padding(4)
            }
            
            HStack(spacing: 4) {
                if let onMoveUp = onMoveUp {
                    Button(action: onMoveUp) {
                        Image(systemName: "arrow.up")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                } else {
                    Spacer()
                        .frame(width: 20)
                }
                
                Text("\(index + 1)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(minWidth: 30)
                
                if let onMoveDown = onMoveDown {
                    Button(action: onMoveDown) {
                        Image(systemName: "arrow.down")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                } else {
                    Spacer()
                        .frame(width: 20)
                }
            }
            
            Text(imageURL.lastPathComponent)
                .font(.caption)
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundColor(.secondary)
        }
        .onAppear(perform: loadImage)
    }
    
    private func loadImage() {
        DispatchQueue.global(qos: .userInitiated).async {
            let loadedImage = NSImage(contentsOf: imageURL)
            DispatchQueue.main.async {
                self.image = loadedImage
            }
        }
    }
}

struct ImageDropDelegate: DropDelegate {
    @Binding var selectedImages: [URL]
    
    func performDrop(info: DropInfo) -> Bool {
        let itemProviders = info.itemProviders(for: [.fileURL, .image])
        
        for itemProvider in itemProviders {
            itemProvider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, error in
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    DispatchQueue.main.async {
                        if url.isImageFile {
                            selectedImages.append(url)
                        }
                    }
                }
            }
        }
        
        return true
    }
    
    func validateDrop(info: DropInfo) -> Bool {
        return info.hasItemsConforming(to: [.fileURL, .image])
    }
}

extension URL {
    var isImageFile: Bool {
        let imageExtensions = ["jpg", "jpeg", "png", "gif", "bmp", "tiff", "tif", "heic", "webp"]
        return imageExtensions.contains(pathExtension.lowercased())
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
