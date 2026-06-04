import SwiftUI
import CoreData

struct NewProjectView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @Binding var isPresented: Bool
    
    @State private var projectName = ""
    @State private var projectDescription = ""
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("项目信息") {
                    TextField("项目名称", text: $projectName)
                    
                    TextEditor(text: $projectDescription)
                        .frame(minHeight: 100)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                        )
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                    }
                }
            }
            .formStyle(.grouped)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("创建") {
                        createProject()
                    }
                    .disabled(projectName.isEmpty)
                }
            }
            .navigationTitle("新建项目")
            .navigationBarTitleDisplayMode(.inline)
        }
        .frame(width: 500, height: 350)
    }
    
    private func createProject() {
        let project = Project(context: viewContext)
        project.id = UUID()
        project.name = projectName
        project.projectDescription = projectDescription
        project.createdAt = Date()
        project.updatedAt = Date()
        
        do {
            try viewContext.save()
            dismiss()
        } catch {
            errorMessage = "创建失败: \(error.localizedDescription)"
        }
    }
}
