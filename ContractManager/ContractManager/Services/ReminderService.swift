import Foundation
import UserNotifications
import CoreData

class ReminderService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderService()
    
    private let center = UNUserNotificationCenter.current()
    private var context: NSManagedObjectContext {
        PersistenceController.shared.container.viewContext
    }
    
    private override init() {
        super.init()
        center.delegate = self
        requestAuthorization()
    }
    
    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if granted {
                print("Notification authorization granted")
            } else if let error = error {
                print("Notification authorization error: \(error)")
            }
        }
    }
    
    func checkExpiringContracts() {
        let request: NSFetchRequest<Contract> = Contract.fetchRequest()
        request.predicate = NSPredicate(format: "reminderEnabled == YES AND expiryDate != nil")
        
        do {
            let contracts = try context.fetch(request)
            
            for contract in contracts {
                if contract.isExpiringSoon && !contract.isExpired {
                    scheduleReminder(for: contract)
                } else {
                    removeReminder(for: contract)
                }
            }
        } catch {
            print("Error checking expiring contracts: \(error)")
        }
    }
    
    func scheduleReminder(for contract: Contract) {
        guard let expiryDate = contract.expiryDate else { return }
        
        removeReminder(for: contract)
        
        let content = UNMutableNotificationContent()
        content.title = "合同即将到期"
        content.subtitle = contract.title
        content.body = "合同「\(contract.title)」还有 \(contract.daysUntilExpiry ?? 0) 天到期，请及时处理。"
        content.sound = .default
        content.userInfo = ["contractId": contract.id.uuidString]
        
        let triggerDate = Calendar.current.date(byAdding: .day, value: -Int(contract.reminderDays), to: expiryDate) ?? Date()
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: contract.id.uuidString,
            content: content,
            trigger: trigger
        )
        
        center.add(request) { error in
            if let error = error {
                print("Error scheduling reminder: \(error)")
            }
        }
    }
    
    func removeReminder(for contract: Contract) {
        center.removePendingNotificationRequests(withIdentifiers: [contract.id.uuidString])
    }
    
    func removeAllReminders() {
        center.removeAllPendingNotificationRequests()
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        return [.banner, .sound]
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let userInfo = response.notification.request.content.userInfo
        if let contractId = userInfo["contractId"] as? String {
            NotificationCenter.default.post(
                name: .showContractFromNotification,
                object: contractId
            )
        }
    }
}

extension Notification.Name {
    static let showContractFromNotification = Notification.Name("showContractFromNotification")
}
