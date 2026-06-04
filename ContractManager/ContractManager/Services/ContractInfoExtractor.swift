import Foundation

struct ExtractedContractInfo {
    var partyA: String?
    var partyB: String?
    var amount: Double?
    var currency: String?
    var signDate: Date?
    var expiryDate: Date?
    var keyClauses: [String]
}

class ContractInfoExtractor {
    static let shared = ContractInfoExtractor()
    
    private init() {}
    
    func extractInfo(from text: String) -> ExtractedContractInfo {
        var info = ExtractedContractInfo(keyClauses: [])
        
        info.partyA = extractPartyA(from: text)
        info.partyB = extractPartyB(from: text)
        (info.amount, info.currency) = extractAmount(from: text)
        info.signDate = extractSignDate(from: text)
        info.expiryDate = extractExpiryDate(from: text)
        info.keyClauses = extractKeyClauses(from: text)
        
        return info
    }
    
    private func extractPartyA(from text: String) -> String? {
        let patterns = [
            #"甲方[：:]\s*([^\n，。；]+)"#,
            #"甲方（[^）]*）[：:]\s*([^\n，。；]+)"#,
            #"发包方[：:]\s*([^\n，。；]+)"#,
            #"委托人[：:]\s*([^\n，。；]+)"#,
            #"Party\s*A[：:]\s*([^\n,.;]+)"#
        ]
        
        for pattern in patterns {
            if let result = text.firstMatch(pattern: pattern) {
                return result.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return nil
    }
    
    private func extractPartyB(from text: String) -> String? {
        let patterns = [
            #"乙方[：:]\s*([^\n，。；]+)"#,
            #"乙方（[^）]*）[：:]\s*([^\n，。；]+)"#,
            #"承包方[：:]\s*([^\n，。；]+)"#,
            #"受托方[：:]\s*([^\n，。；]+)"#,
            #"Party\s*B[：:]\s*([^\n,.;]+)"#
        ]
        
        for pattern in patterns {
            if let result = text.firstMatch(pattern: pattern) {
                return result.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return nil
    }
    
    private func extractAmount(from text: String) -> (Double?, String?) {
        let patterns = [
            #"人民币\s*([0-9,]+(?:\.[0-9]+)?)\s*元"#,
            #"￥([0-9,]+(?:\.[0-9]+)?)"#,
            #"金额[：:]\s*人民币\s*([0-9,]+(?:\.[0-9]+)?)\s*元"#,
            #"合同金额[：:]\s*([0-9,]+(?:\.[0-9]+)?)\s*元"#,
            #"总价款[：:]\s*([0-9,]+(?:\.[0-9]+)?)\s*元"#,
            #"RMB\s*([0-9,]+(?:\.[0-9]+)?)"#,
            #"\$\s*([0-9,]+(?:\.[0-9]+)?)"#,
            #"USD\s*([0-9,]+(?:\.[0-9]+)?)"#
        ]
        
        for pattern in patterns {
            if let result = text.firstMatch(pattern: pattern) {
                let cleanAmount = result.replacingOccurrences(of: ",", with: "")
                if let amount = Double(cleanAmount) {
                    var currency = "CNY"
                    if pattern.contains("$") || pattern.contains("USD") {
                        currency = "USD"
                    }
                    return (amount, currency)
                }
            }
        }
        return (nil, nil)
    }
    
    private func extractSignDate(from text: String) -> Date? {
        let patterns = [
            #"签订日期[：:]\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#,
            #"签署日期[：:]\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#,
            #"合同签订[于在]*\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#,
            #"Date\s*of\s*Signing[：:]\s*(\d{4})[-/](\d{1,2})[-/](\d{1,2})"#
        ]
        
        for pattern in patterns {
            if let result = text.firstMatchWithGroups(pattern: pattern) {
                if result.count >= 4,
                   let year = Int(result[1]),
                   let month = Int(result[2]),
                   let day = Int(result[3]) {
                    let components = DateComponents(year: year, month: month, day: day)
                    return Calendar.current.date(from: components)
                }
            }
        }
        return nil
    }
    
    private func extractExpiryDate(from text: String) -> Date? {
        let patterns = [
            #"有效期至[：:]\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#,
            #"到期日期[：:]\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#,
            #"有效期限[：:]\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?\s*至\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#,
            #"本合同有效期为.*年.*月.*日起至\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#,
            #"有效期\s*(\d{4})[年/-](\d{1,2})[月/-](\d{1,2})[日号]?"#
        ]
        
        for pattern in patterns {
            if let result = text.firstMatchWithGroups(pattern: pattern) {
                let groupCount = result.count - 1
                if groupCount >= 6 {
                    if let year = Int(result[4]),
                       let month = Int(result[5]),
                       let day = Int(result[6]) {
                        let components = DateComponents(year: year, month: month, day: day)
                        return Calendar.current.date(from: components)
                    }
                } else if groupCount >= 3 {
                    if let year = Int(result[1]),
                       let month = Int(result[2]),
                       let day = Int(result[3]) {
                        let components = DateComponents(year: year, month: month, day: day)
                        return Calendar.current.date(from: components)
                    }
                }
            }
        }
        return nil
    }
    
    private func extractKeyClauses(from text: String) -> [String] {
        var clauses: [String] = []
        
        let clausePatterns = [
            #"第[一二三四五六七八九十\d]+条\s*[^。\n]+。"#,
            #"（[一二三四五六七八九十\d]+）\s*[^。\n]+。"#,
            #"(\d+)\.\s*[^。\n]+。"#,
            #"违约责任[：:][^\n]+"#,
            #"保密条款[：:][^\n]+"#,
            #"争议解决[：:][^\n]+"#,
            #"不可抗力[：:][^\n]+"#
        ]
        
        for pattern in clausePatterns {
            let matches = text.matches(pattern: pattern)
            clauses.append(contentsOf: matches)
        }
        
        return Array(Set(clauses)).prefix(10).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
}

extension String {
    func firstMatch(pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        
        let range = NSRange(self.startIndex..., in: self)
        if let match = regex.firstMatch(in: self, options: [], range: range) {
            if match.numberOfRanges > 1 {
                if let range = Range(match.range(at: 1), in: self) {
                    return String(self[range])
                }
            }
        }
        return nil
    }
    
    func firstMatchWithGroups(pattern: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        
        let range = NSRange(self.startIndex..., in: self)
        if let match = regex.firstMatch(in: self, options: [], range: range) {
            var groups: [String] = []
            for i in 0..<match.numberOfRanges {
                if let range = Range(match.range(at: i), in: self) {
                    groups.append(String(self[range]))
                }
            }
            return groups
        }
        return nil
    }
    
    func matches(pattern: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return []
        }
        
        let range = NSRange(self.startIndex..., in: self)
        let matches = regex.matches(in: self, options: [], range: range)
        
        return matches.compactMap { match in
            if let range = Range(match.range, in: self) {
                return String(self[range])
            }
            return nil
        }
    }
}
