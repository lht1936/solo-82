import SwiftUI
import CoreData
import PDFKit

struct ContractDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var contract: Contract
    @State private var isEditing = false
    @State private var showingDeleteConfirmation = false
    @State private var showingPreview = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerView
                
                if isEditing {
                    editForm
                } else {
                    detailContent
                }
            }
            .padding()
        }
        .toolbar {
            ToolbarItemGroup {
                Button(action: { isEditing.toggle() }) {
                    Label(isEditing ? "完成" : "编辑", systemImage: isEditing ? "checkmark" : "pencil")
                }
                
                Button(action: { showingPreview = true }) {
                    Label("预览", systemImage: "eye")
                }
                
                Button(action: { showingDeleteConfirmation = true }) {
                    Label("删除", systemImage: "trash")
                }
                .foregroundColor(.red)
            }
        }
        .confirmationDialog("确认删除", isPresented: $showingDeleteConfirmation) {
            Button("删除合同", role: .destructive) {
                deleteContract()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后无法恢复，确定要删除吗？")
        }
        .sheet(isPresented: $showingPreview) {
            ContractPreviewView(contract: contract)
        }
    }
    
    private var headerView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: contract.fileType == "pdf" ? "doc.text.fill" : "doc.fill")
                    .font(.title)
                    .foregroundColor(contract.fileType == "pdf" ? .red : .blue)
                
                Text(contract.title)
                    .font(.title)
                    .fontWeight(.bold)
                
                Spacer()
                
                if contract.isExpired {
                    Text("已过期")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.2))
                        .foregroundColor(.red)
                        .cornerRadius(4)
                } else if contract.isExpiringSoon {
                    Text("即将到期")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.2))
                        .foregroundColor(.orange)
                        .cornerRadius(4)
                }
            }
            
            Text("文件名: \(contract.fileName)")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    private var detailContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            GroupBox("合同各方") {
                VStack(alignment: .leading, spacing: 12) {
                    InfoRow(label: "甲方", value: contract.partyA ?? "未填写")
                    Divider()
                    InfoRow(label: "乙方", value: contract.partyB ?? "未填写")
                }
                .padding(.vertical, 8)
            }
            
            GroupBox("金额与日期") {
                VStack(alignment: .leading, spacing: 12) {
                    InfoRow(label: "合同金额", value: formatAmount(contract.amount, currency: contract.currency))
                    Divider()
                    InfoRow(label: "签署日期", value: contract.signDate?.formatted(date: .long, time: .omitted) ?? "未填写")
                    Divider()
                    InfoRow(label: "到期日期", value: contract.expiryDate?.formatted(date: .long, time: .omitted) ?? "未填写")
                    if let days = contract.daysUntilExpiry {
                        Divider()
                        InfoRow(label: "剩余天数", value: "\(max(0, days)) 天")
                    }
                }
                .padding(.vertical, 8)
            }
            
            GroupBox("提醒设置") {
                VStack(alignment: .leading, spacing: 12) {
                    InfoRow(label: "提醒开关", value: contract.reminderEnabled ? "开启" : "关闭")
                    Divider()
                    InfoRow(label: "提前提醒", value: "\(contract.reminderDays) 天")
                }
                .padding(.vertical, 8)
            }
            
            GroupBox("关键条款") {
                if let clauses = contract.keyClauses, !clauses.isEmpty {
                    Text(clauses)
                        .font(.body)
                        .padding(.vertical, 8)
                } else {
                    Text("暂无提取的关键条款")
                        .foregroundColor(.secondary)
                        .padding(.vertical, 8)
                }
            }
            
            if let project = contract.project {
                GroupBox("所属项目") {
                    HStack {
                        Image(systemName: "folder.fill")
                            .foregroundColor(.blue)
                        Text(project.name)
                    }
                    .padding(.vertical, 8)
                }
            }
            
            GroupBox("OCR 文本") {
                if let ocrText = contract.ocrText, !ocrText.isEmpty {
                    Text(ocrText)
                        .font(.caption)
                        .lineLimit(50)
                        .padding(.vertical, 8)
                } else {
                    Text("暂无 OCR 文本")
                        .foregroundColor(.secondary)
                        .padding(.vertical, 8)
                }
            }
        }
    }
    
    private var editForm: some View {
        VStack(alignment: .leading, spacing: 16) {
            EditFormContent(contract: contract)
        }
    }
    
    private func formatAmount(_ amount: Double, currency: String?) -> String {
        if amount == 0 { return "未填写" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency ?? "CNY"
        return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }
    
    private func deleteContract() {
        viewContext.delete(contract)
        try? viewContext.save()
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 100, alignment: .leading)
            
            Text(value)
                .font(.body)
            
            Spacer()
        }
    }
}

struct EditFormContent: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var contract: Contract
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.name, ascending: true)],
        animation: .default
    ) private var projects: FetchedResults<Project>
    
    var body: some View {
        GroupBox("基本信息") {
            Form {
                TextField("合同标题", text: Binding(
                    get: { contract.title },
                    set: { contract.title = $0 }
                ))
                
                TextField("甲方", text: Binding(
                    get: { contract.partyA ?? "" },
                    set: { contract.partyA = $0 }
                ))
                
                TextField("乙方", text: Binding(
                    get: { contract.partyB ?? "" },
                    set: { contract.partyB = $0 }
                ))
            }
            .padding(.vertical, 8)
        }
        
        GroupBox("金额与日期") {
            Form {
                TextField("金额", value: Binding(
                    get: { contract.amount },
                    set: { contract.amount = $0 }
                ), format: .number)
                
                TextField("货币", text: Binding(
                    get: { contract.currency ?? "CNY" },
                    set: { contract.currency = $0 }
                ))
                
                DatePicker("签署日期", selection: Binding(
                    get: { contract.signDate ?? Date() },
                    set: { contract.signDate = $0 }
                ), displayedComponents: .date)
                
                DatePicker("到期日期", selection: Binding(
                    get: { contract.expiryDate ?? Date() },
                    set: { contract.expiryDate = $0 }
                ), displayedComponents: .date)
            }
            .padding(.vertical, 8)
        }
        
        GroupBox("提醒设置") {
            Form {
                Toggle("启用提醒", isOn: Binding(
                    get: { contract.reminderEnabled },
                    set: { contract.reminderEnabled = $0 }
                ))
                
                Stepper("提前 \(contract.reminderDays) 天提醒", value: Binding(
                    get: { contract.reminderDays },
                    set: { contract.reminderDays = $0 }
                ), in: 1...365)
            }
            .padding(.vertical, 8)
        }
        
        GroupBox("项目归属") {
            Form {
                Picker("所属项目", selection: Binding(
                    get: { contract.project as? Project },
                    set: { contract.project = $0 }
                )) {
                    Text("无").tag(nil as Project?)
                    ForEach(projects, id: \.self) { project in
                        Text(project.name).tag(project as Project?)
                    }
                }
            }
            .padding(.vertical, 8)
        }
        
        Button("保存更改") {
            try? viewContext.save()
            ReminderService.shared.scheduleReminder(for: contract)
        }
        .buttonStyle(.borderedProminent)
    }
}

struct ContractPreviewView: View {
    let contract: Contract
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                if let fileData = try? FileStorageService.shared.getContractFile(fileId: contract.id.uuidString),
                   let pdfDocument = PDFDocument(data: fileData) {
                    PDFKitView(document: pdfDocument)
                } else {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "eye.slash")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text("无法预览")
                            .font(.title)
                            .fontWeight(.semibold)
                        Text("文件损坏或格式不支持")
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .navigationTitle(contract.title)
        }
        .frame(width: 800, height: 600)
    }
}

struct PDFKitView: NSViewRepresentable {
    let document: PDFDocument
    
    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        return pdfView
    }
    
    func updateNSView(_ nsView: PDFView, context: Context) {
        nsView.document = document
    }
}
