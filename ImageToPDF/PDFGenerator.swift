import Foundation
import PDFKit
import AppKit

class PDFGenerator {
    static let shared = PDFGenerator()
    
    private init() { }
    
    func generatePDF(from imageURLs: [URL], to outputURL: URL) throws {
        guard !imageURLs.isEmpty else {
            throw PDFError.noImagesProvided
        }
        
        let pdfDocument = PDFDocument()
        
        for (index, imageURL) in imageURLs.enumerated() {
            guard let image = NSImage(contentsOf: imageURL) else {
                throw PDFError.failedToLoadImage(index: index, url: imageURL)
            }
            
            guard let pdfPage = createPDFPage(from: image) else {
                throw PDFError.failedToCreatePage(index: index)
            }
            
            pdfDocument.insert(pdfPage, at: pdfDocument.pageCount)
        }
        
        guard pdfDocument.write(to: outputURL) else {
            throw PDFError.failedToWritePDF
        }
    }
    
    private func createPDFPage(from image: NSImage) -> PDFPage? {
        let imageSize = image.size
        
        let pdfData = NSMutableData()
        let consumer = CGDataConsumer(data: pdfData as CFMutableData)!
        
        var mediaBox = CGRect(origin: .zero, size: imageSize)
        guard let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }
        
        context.beginPDFPage(nil)
        
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            context.endPDFPage()
            context.closePDF()
            return nil
        }
        
        context.draw(cgImage, in: mediaBox)
        
        context.endPDFPage()
        context.closePDF()
        
        return PDFPage(image: NSImage(data: pdfData as Data) ?? image)
    }
}

enum PDFError: LocalizedError {
    case noImagesProvided
    case failedToLoadImage(index: Int, url: URL)
    case failedToCreatePage(index: Int)
    case failedToWritePDF
    
    var errorDescription: String? {
        switch self {
        case .noImagesProvided:
            return "没有提供图片"
        case .failedToLoadImage(let index, let url):
            return "无法加载第 \(index + 1) 张图片: \(url.lastPathComponent)"
        case .failedToCreatePage(let index):
            return "无法为第 \(index + 1) 张图片创建PDF页面"
        case .failedToWritePDF:
            return "无法写入PDF文件"
        }
    }
}
