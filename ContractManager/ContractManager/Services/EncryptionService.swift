import Foundation
import CryptoKit
import Security

class EncryptionService {
    static let shared = EncryptionService()
    
    private let keychainTag = "com.contractmanager.encryptionkey"
    
    private init() {}
    
    private func getOrCreateEncryptionKey() throws -> SymmetricKey {
        if let existingKeyData = getKeyFromKeychain() {
            return SymmetricKey(data: existingKeyData)
        }
        
        let newKey = SymmetricKey(size: .bits256)
        try saveKeyToKeychain(newKey)
        return newKey
    }
    
    private func getKeyFromKeychain() -> Data? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassKey,
            kSecAttrApplicationTag: keychainTag.data(using: .utf8)!,
            kSecAttrKeyType: kSecAttrKeyTypeAES,
            kSecReturnData: kCFBooleanTrue!,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        
        var data: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &data)
        
        guard status == errSecSuccess, let keyData = data as? Data else {
            return nil
        }
        
        return keyData
    }
    
    private func saveKeyToKeychain(_ key: SymmetricKey) throws {
        let keyData = key.withUnsafeBytes { Data($0) }
        
        let query: [CFString: Any] = [
            kSecClass: kSecClassKey,
            kSecAttrApplicationTag: keychainTag.data(using: .utf8)!,
            kSecAttrKeyType: kSecAttrKeyTypeAES,
            kSecValueData: keyData,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlocked
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        
        guard status == errSecSuccess else {
            throw EncryptionError.keychainError(status)
        }
    }
    
    func encrypt(data: Data) throws -> Data {
        let key = try getOrCreateEncryptionKey()
        let sealedBox = try AES.GCM.seal(data, using: key)
        return sealedBox.combined!
    }
    
    func decryptData(_ data: Data) throws -> Data {
        let key = try getOrCreateEncryptionKey()
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        return try AES.GCM.open(sealedBox, using: key)
    }
    
    func encrypt(string: String) throws -> Data {
        guard let data = string.data(using: .utf8) else {
            throw EncryptionError.invalidData
        }
        return try encrypt(data: data)
    }
    
    func decryptString(_ data: Data) throws -> String {
        let decryptedData = try decryptData(data)
        guard let string = String(data: decryptedData, encoding: .utf8) else {
            throw EncryptionError.invalidData
        }
        return string
    }
}

enum EncryptionError: Error {
    case keychainError(OSStatus)
    case invalidData
    case encryptionFailed
    case decryptionFailed
}
