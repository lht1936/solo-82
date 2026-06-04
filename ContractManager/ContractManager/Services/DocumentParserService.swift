import Foundation
import PDFKit
import Vision

class DocumentParserService {
    static let shared = DocumentParserService()
    
    private init() {}
    
    func parsePDF(data: Data) async throws -> String {
        guard let pdfDocument = PDFDocument(data: data) else {
            throw DocumentError.invalidPDF
        }
        
        var fullText = ""
        let pageCount = pdfDocument.pageCount
        
        for pageIndex in 0..<pageCount {
            if let page = pdfDocument.page(at: pageIndex) {
                if let pageText = page.string {
                    fullText += pageText + "\n\n"
                }
                
                if pageText?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true {
                    let ocrText = try await performOCR(on: page)
                    fullText += ocrText + "\n\n"
                }
            }
        }
        
        return fullText
    }
    
    func parseWord(data: Data) async throws -> String {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".docx")
        try data.write(to: tempURL)
        
        defer {
            try? FileManager.default.removeItem(at: tempURL)
        }
        
        return try await extractTextFromDocx(url: tempURL)
    }
    
    private func extractTextFromDocx(url: URL) async throws -> String {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        
        try fileManager.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer {
            try? fileManager.removeItem(at: tempDir)
        }
        
        try await withCheckedThrowingContinuation { continuation in
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
            task.arguments = ["-o", url.path, "-d", tempDir.path]
            
            task.terminationHandler = { process in
                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: DocumentError.wordExtractionFailed)
                }
            }
            
            do {
                try task.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
        
        let documentXML = tempDir.appendingPathComponent("word/document.xml")
        let xmlData = try Data(contentsOf: documentXML)
        
        return try extractTextFromXML(data: xmlData)
    }
    
    private func extractTextFromXML(data: Data) throws -> String {
        let parser = XMLParser(data: data)
        let delegate = WordXMLParserDelegate()
        parser.delegate = delegate
        
        if parser.parse() {
            return delegate.text
        } else {
            throw DocumentError.xmlParsingFailed
        }
    }
    
    private func performOCR(on page: PDFPage) async throws -> String {
        guard let pageImage = page.thumbnail(of: NSSize(width: 1000, height: 1400), for: .mediaBox) as? NSImage else {
            return ""
        }
        
        guard let cgImage = pageImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return ""
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: "")
                    return
                }
                
                let text = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }.joined(separator: "\n")
                
                continuation.resume(returning: text)
            }
            
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.usesLanguageCorrection = true
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

class WordXMLParserDelegate: NSObject, XMLParserDelegate {
    var text = ""
    private var inText = false
    
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        if elementName == "w:t" {
            inText = true
        }
    }
    
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inText {
            text += string
        }
    }
    
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "w:t" {
            inText = false
        }
        if elementName == "w:p" {
            text += "\n"
        }
    }
}

enum DocumentError: Error {
    case invalidPDF
    case wordExtractionFailed
    case xmlParsingFailed
    case unsupportedFormat
}
