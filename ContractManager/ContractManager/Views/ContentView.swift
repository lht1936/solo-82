import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedSidebarItem: SidebarItem? = .allContracts
    @State private var selectedProject: Project?
    @State private var selectedContract: Contract?
    @State private var showingImportSheet = false
    @State private var showingNewProjectSheet = false
    @State private var searchText = ""
    
    enum SidebarItem: Hashable {
        case allContracts
        case expiring
        case expired
        case projects
        case project(Project)
    }
    
    var body: some View {
        NavigationSplitView {
            SidebarView(
                selectedSidebarItem: $selectedSidebarItem,
                selectedProject: $selectedProject,
                showingNewProjectSheet: $showingNewProjectSheet
            )
        } content: {
            ContractListView(
                selectedSidebarItem: selectedSidebarItem,
                selectedProject: selectedProject,
                selectedContract: $selectedContract,
                searchText: searchText
            )
        } detail: {
            if let contract = selectedContract {
                ContractDetailView(contract: contract)
            } else {
                Text("选择一个合同查看详情")
                    .font(.title)
                    .foregroundColor(.secondary)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button(action: { showingImportSheet = true }) {
                    Label("导入合同", systemImage: "square.and.arrow.down")
                }
            }
            ToolbarItemGroup(placement: .automatic) {
                TextField("搜索合同...", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
            }
        }
        .sheet(isPresented: $showingImportSheet) {
            ImportContractView(isPresented: $showingImportSheet)
        }
        .sheet(isPresented: $showingNewProjectSheet) {
            NewProjectView(isPresented: $showingNewProjectSheet)
        }
        .onAppear {
            ReminderService.shared.checkExpiringContracts()
        }
    }
}

struct SidebarView: View {
    @Binding var selectedSidebarItem: ContentView.SidebarItem?
    @Binding var selectedProject: Project?
    @Binding var showingNewProjectSheet: Bool
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Project.name, ascending: true)],
        animation: .default
    ) private var projects: FetchedResults<Project>
    
    var body: some View {
        List(selection: $selectedSidebarItem) {
            Section("概览") {
                Label("全部合同", systemImage: "doc.text")
                    .tag(ContentView.SidebarItem.allContracts)
                Label("即将到期", systemImage: "clock")
                    .tag(ContentView.SidebarItem.expiring)
                Label("已过期", systemImage: "exclamationmark.triangle")
                    .tag(ContentView.SidebarItem.expired)
            }
            
            Section("项目") {
                ForEach(projects, id: \.self) { project in
                    Label(project.name, systemImage: "folder")
                        .tag(ContentView.SidebarItem.project(project))
                }
                
                Button(action: { showingNewProjectSheet = true }) {
                    Label("新建项目", systemImage: "plus.circle")
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("合同管理器")
    }
}

struct ContractListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    let selectedSidebarItem: ContentView.SidebarItem?
    let selectedProject: Project?
    @Binding var selectedContract: Contract?
    let searchText: String
    
    @FetchRequest private var contracts: FetchedResults<Contract>
    
    init(selectedSidebarItem: ContentView.SidebarItem?, selectedProject: Project?, selectedContract: Binding<Contract?>, searchText: String) {
        self.selectedSidebarItem = selectedSidebarItem
        self.selectedProject = selectedProject
        self._selectedContract = selectedContract
        self.searchText = searchText
        
        let request: NSFetchRequest<Contract> = Contract.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Contract.createdAt, ascending: false)]
        
        var predicates: [NSPredicate] = []
        
        if !searchText.isEmpty {
            predicates.append(NSPredicate(format: "title CONTAINS[cd] %@ OR partyA CONTAINS[cd] %@ OR partyB CONTAINS[cd] %@", searchText, searchText, searchText))
        }
        
        switch selectedSidebarItem {
        case .expiring:
            predicates.append(NSPredicate(format: "expiryDate != nil AND expiryDate >= %@", Date() as CVarArg))
            if let futureDate = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
                predicates.append(NSPredicate(format: "expiryDate <= %@", futureDate as CVarArg))
            }
        case .expired:
            predicates.append(NSPredicate(format: "expiryDate != nil AND expiryDate < %@", Date() as CVarArg))
        case .project(let project):
            predicates.append(NSPredicate(format: "project == %@", project))
        default:
            break
        }
        
        if !predicates.isEmpty {
            request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        }
        
        self._contracts = FetchRequest(fetchRequest: request)
    }
    
    var body: some View {
        List(selection: $selectedContract) {
            if contracts.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "doc.text")
                        .font(.system(size: 50))
                        .foregroundColor(.secondary)
                    Text("暂无合同")
                        .font(.title)
                        .fontWeight(.semibold)
                    Text("点击「导入合同」开始添加")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ForEach(contracts, id: \.self) { contract in
                    ContractRowView(contract: contract)
                        .tag(contract)
                }
            }
        }
        .listStyle(.inset)
        .navigationTitle(titleForSelectedItem)
    }
    
    private var titleForSelectedItem: String {
        switch selectedSidebarItem {
        case .allContracts, .none:
            return "全部合同"
        case .expiring:
            return "即将到期"
        case .expired:
            return "已过期"
        case .project(let project):
            return project.name
        default:
            return "合同"
        }
    }
}

struct ContractRowView: View {
    let contract: Contract
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(contract.title)
                    .font(.headline)
                
                Spacer()
                
                if contract.isExpired {
                    Label("已过期", systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                        .font(.caption)
                } else if contract.isExpiringSoon {
                    Label("即将到期", systemImage: "clock.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                }
            }
            
            HStack {
                if let partyA = contract.partyA, let partyB = contract.partyB {
                    Text("\(partyA) → \(partyB)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if contract.amount > 0 {
                    Text(formatAmount(contract.amount, currency: contract.currency))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
            }
            
            if let expiryDate = contract.expiryDate {
                Text("到期: \(expiryDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
    
    private func formatAmount(_ amount: Double, currency: String?) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency ?? "CNY"
        return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }
}
