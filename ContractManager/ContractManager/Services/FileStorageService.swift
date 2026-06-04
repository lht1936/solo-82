import Foundation

class FileStorageService {
    static let shared = FileStorageService()
    
    private let fileManager = FileManager.default
    private let contractsDirectory: URL
    
    private init() {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        contractsDirectory = appSupport.appendingPathComponent("ContractManager/Contracts", isDirectory: true)
        
        try? fileManager.createDirectory(at: contractsDirectory, withIntermediateDirectories: true)
    }
    
    func saveContractFile(data: Data, fileName: String, encrypt: Bool = true) throws -> String {
        let fileId = UUID().uuidString
        let fileURL = contractsDirectory.appendingPathComponent("\(fileId).dat")
        
        var dataToSave = data
        if encrypt {
            dataToSave = try EncryptionService.shared.encrypt(data: data)
        }
        
        try dataToSave.write(to: fileURL)
        return fileId
    }
    
    func getContractFile(fileId: String, encrypted: Bool = true) throws -> Data {
        let fileURL = contractsDirectory.appendingPathComponent("\(fileId).dat")
        let data = try Data(contentsOf: fileURL)
        
        if encrypted {
            return try EncryptionService.shared.decryptData(data)
        }
        return data
    }
    
    func deleteContractFile(fileId: String) throws {
        let fileURL = contractsDirectory.appendingPathComponent("\(fileId).dat")
        try fileManager.removeItem(at: fileURL)
    }
    
    func getContractsDirectorySize() throws -> Int64 {
        let files = try fileManager.contentsOfDirectory(at: contractsDirectory, includingPropertiesForKeys: [.fileSizeKey])
        var totalSize: Int64 = 0
        
        for file in files {
            let attributes = try file.resourceValues(forKeys: [.fileSizeKey])
            totalSize += Int64(attributes.fileSize ?? 0)
        }
        
        return totalSize
    }
}
