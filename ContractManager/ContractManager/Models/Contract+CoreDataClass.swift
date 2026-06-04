import Foundation
import CoreData

@objc(Contract)
public class Contract: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var title: String
    @NSManaged public var fileName: String
    @NSManaged public var fileType: String
    @NSManaged public var partyA: String?
    @NSManaged public var partyB: String?
    @NSManaged public var amount: Double
    @NSManaged public var currency: String?
    @NSManaged public var signDate: Date?
    @NSManaged public var expiryDate: Date?
    @NSManaged public var keyClauses: String?
    @NSManaged public var ocrText: String?
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date
    @NSManaged public var project: Project?
    @NSManaged public var isEncrypted: Bool
    @NSManaged public var reminderDays: Int32
    @NSManaged public var reminderEnabled: Bool
}

extension Contract {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Contract> {
        return NSFetchRequest<Contract>(entityName: "Contract")
    }
    
    var isExpiringSoon: Bool {
        guard let expiryDate = expiryDate else { return false }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: expiryDate).day ?? 0
        return days >= 0 && days <= Int(reminderDays)
    }
    
    var isExpired: Bool {
        guard let expiryDate = expiryDate else { return false }
        return Date() > expiryDate
    }
    
    var daysUntilExpiry: Int? {
        guard let expiryDate = expiryDate else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: expiryDate).day
    }
}
