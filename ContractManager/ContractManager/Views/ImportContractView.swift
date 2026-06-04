import SwiftUI
import CoreData
import UniformTypeIdentifiers

extension UTType {
    static let docx = UTType(filenameExtension: "docx")!
}

struct ImportContractView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @Binding var isPresented: Bool
    
    @State private var isDragging = false
    @State private var isProcessing = false
    @State private var progress: Double = 0
    @State private var errorMessage: String?
    @State private var extractedInfo: ExtractedContractInfo?
    @State private var selectedFileURL: URL?
    @State private var fileData: Data?
    @State private var fileName = ""
    @State private var fileType = ""
    
    @State private var contractTitle = ""
    @State private var partyA = ""
    @State private var partyB = ""
    @State private var amount: Double = 0
    @State private var currency = "CNY"
    @State private var signDate: Date?
    @State private var expiryDate: Date?
    @State private var keyClauses = ""
    @State private var ocrText = ""
    @State private var selectedProject: Project?
    @State private var reminderEnabled = true
    @State private var reminderDays: Int32 = 30
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.name, ascending: true)],
        animation: .default
    ) private var projects: FetchedResults<Project>
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if selectedFileURL == nil {
                        dropZone
                    } else if isProcessing {
                        processingView
                    } else {
                        editAndSaveView
                    }
                    
                    if let error = errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                .padding()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if selectedFileURL != nil && !isProcessing {
                        Button("保存") {
                            saveContract()
                        }
                        .disabled(contractTitle.isEmpty)
                    }
                }
            }
            .navigationTitle("导入合同")
        }
        .frame(width: 600, height: 700)
    }
    
    private var dropZone: some View {
        VStack(spacing: 20) {
            Image(systemName: "square.and.arrow.down")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            Text("拖放 PDF 或 Word 文件到这里")
                .font(.headline)
            
            Text("或")
                .foregroundColor(.secondary)
            
            Button("选择文件") {
                openFilePicker()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, minHeight: 300)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .stroke(style: StrokeStyle(lineWidth: 2, dash: [10, 5]))
                .foregroundColor(isDragging ? .blue : .gray.opacity(0.5))
        )
        .onDrop(of: [.fileURL], isTargeted: $isDragging) { providers in
            handleDrop(providers: providers)
        }
    }
    
    private var processingView: some View {
        VStack(spacing: 20) {
            ProgressView(value: progress) {
                Text("正在解析文档...")
            } currentValueLabel: {
                Text("\(Int(progress * 100))%")
            }
            .progressViewStyle(.linear)
            
            Text("正在提取合同信息，请稍候...")
                .foregroundColor(.secondary)
        }
        .padding()
    }
    
    private var editAndSaveView: some View {
        VStack(alignment: .leading, spacing: 16) {
            GroupBox("文件信息") {
                HStack {
                    Image(systemName: fileType == "pdf" ? "doc.text.fill" : "doc.fill")
                        .foregroundColor(fileType == "pdf" ? .red : .blue)
                    Text(fileName)
                    Spacer()
                    Button("重新选择") {
                        resetSelection()
                    }
                }
                .padding(.vertical, 8)
            }
            
            GroupBox("合同信息") {
                Form {
                    TextField("合同标题", text: $contractTitle)
                    
                    TextField("甲方", text: $partyA)
                    
                    TextField("乙方", text: $partyB)
                    
                    HStack {
                        TextField("金额", value: $amount, format: .number)
                        Picker("货币", selection: $currency) {
                            Text("CNY").tag("CNY")
                            Text("USD").tag("USD")
                            Text("EUR").tag("EUR")
                        }
                        .frame(width: 100)
                    }
                    
                    DatePicker("签署日期", selection: Binding(
                        get: { signDate ?? Date() },
                        set: { signDate = $0 }
                    ), displayedComponents: .date)
                    
                    DatePicker("到期日期", selection: Binding(
                        get: { expiryDate ?? Date() },
                        set: { expiryDate = $0 }
                    ), displayedComponents: .date)
                    
                    Picker("所属项目", selection: $selectedProject) {
                        Text("无").tag(nil as Project?)
                        ForEach(projects, id: \.self) { project in
                            Text(project.name).tag(project as Project?)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            
            GroupBox("提醒设置") {
                Form {
                    Toggle("启用到期提醒", isOn: $reminderEnabled)
                    
                    if reminderEnabled {
                        Stepper("提前 \(reminderDays) 天提醒", value: Binding(
                            get: { Int(reminderDays) },
                            set: { reminderDays = Int32($0) }
                        ), in: 1...365)
                    }
                }
                .padding(.vertical, 8)
            }
            
            GroupBox("关键条款") {
                TextEditor(text: $keyClauses)
                    .frame(minHeight: 100)
                    .font(.body)
            }
        }
    }
    
    private func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.pdf, .docx]
        
        if panel.runModal() == .OK, let url = panel.url {
            processFile(at: url)
        }
    }
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, error in
            DispatchQueue.main.async {
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    processFile(at: url)
                }
            }
        }
        return true
    }
    
    private func processFile(at url: URL) {
        selectedFileURL = url
        fileName = url.lastPathComponent
        fileType = url.pathExtension.lowercased()
        
        guard fileType == "pdf" || fileType == "docx" else {
            errorMessage = "不支持的文件格式，请使用 PDF 或 Word 文件"
            return
        }
        
        do {
            fileData = try Data(contentsOf: url)
        } catch {
            errorMessage = "无法读取文件: \(error.localizedDescription)"
            return
        }
        
        isProcessing = true
        progress = 0
        errorMessage = nil
        
        Task {
            await parseDocument()
        }
    }
    
    private func parseDocument() async {
        guard let data = fileData else { return }
        
        do {
            var text = ""
            
            if fileType == "pdf" {
                text = try await DocumentParserService.shared.parsePDF(data: data)
            } else if fileType == "docx" {
                text = try await DocumentParserService.shared.parseWord(data: data)
            }
            
            await MainActor.run {
                progress = 0.8
            }
            
            let info = ContractInfoExtractor.shared.extractInfo(from: text)
            
            await MainActor.run {
                progress = 1.0
                extractedInfo = info
                ocrText = text
                contractTitle = fileName.replacingOccurrences(of: ".\(fileType)", with: "")
                partyA = info.partyA ?? ""
                partyB = info.partyB ?? ""
                amount = info.amount ?? 0
                currency = info.currency ?? "CNY"
                signDate = info.signDate
                expiryDate = info.expiryDate
                keyClauses = info.keyClauses.joined(separator: "\n\n")
                isProcessing = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "解析失败: \(error.localizedDescription)"
                isProcessing = false
            }
        }
    }
    
    private func saveContract() {
        guard let data = fileData else { return }
        
        do {
            let fileId = try FileStorageService.shared.saveContractFile(
                data: data,
                fileName: fileName
            )
            
            let contract = Contract(context: viewContext)
            contract.id = UUID(uuidString: fileId) ?? UUID()
            contract.title = contractTitle
            contract.fileName = fileName
            contract.fileType = fileType
            contract.partyA = partyA
            contract.partyB = partyB
            contract.amount = amount
            contract.currency = currency
            contract.signDate = signDate
            contract.expiryDate = expiryDate
            contract.keyClauses = keyClauses
            contract.ocrText = ocrText
            contract.createdAt = Date()
            contract.updatedAt = Date()
            contract.project = selectedProject
            contract.isEncrypted = true
            contract.reminderEnabled = reminderEnabled
            contract.reminderDays = reminderDays
            
            try viewContext.save()
            
            if reminderEnabled {
                ReminderService.shared.scheduleReminder(for: contract)
            }
            
            dismiss()
        } catch {
            errorMessage = "保存失败: \(error.localizedDescription)"
        }
    }
    
    private func resetSelection() {
        selectedFileURL = nil
        fileData = nil
        fileName = ""
        fileType = ""
        extractedInfo = nil
        contractTitle = ""
        partyA = ""
        partyB = ""
        amount = 0
        currency = "CNY"
        signDate = nil
        expiryDate = nil
        keyClauses = ""
        ocrText = ""
        errorMessage = nil
    }
}
