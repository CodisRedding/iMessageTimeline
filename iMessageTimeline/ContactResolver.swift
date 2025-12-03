import Contacts

final class ContactResolver {
    static let shared = ContactResolver()
    private let store = CNContactStore()
    private var cache: [String: String] = [:]

    private init() {}

    func name(for identifier: String) -> String {
        let clean = identifier.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)

        if let cached = cache[clean] {
            return cached
        }

        var result = identifier

        // Run on main thread — this is critical
        let semaphore = DispatchSemaphore(value: 0)
        DispatchQueue.main.async {
            let keys = [CNContactPhoneNumbersKey, CNContactGivenNameKey, CNContactFamilyNameKey] as [CNKeyDescriptor]
            let request = CNContactFetchRequest(keysToFetch: keys)

            try? self.store.enumerateContacts(with: request) { contact, _ in
                for phone in contact.phoneNumbers {
                    let phoneStr = phone.value.stringValue
                    let phoneClean = phoneStr.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)

                    if phoneClean.contains(clean) || clean.contains(phoneClean) || phoneClean == clean {
                        let name = [contact.givenName, contact.familyName]
                            .filter { !$0.isEmpty }
                            .joined(separator: " ")
                        if !name.isEmpty {
                            result = name
                            return
                        }
                    }
                }
            }
            self.cache[clean] = result
            semaphore.signal()
        }

        // Wait max 2 seconds
        _ = semaphore.wait(timeout: .now() + 2.0)
        return result
    }
}
