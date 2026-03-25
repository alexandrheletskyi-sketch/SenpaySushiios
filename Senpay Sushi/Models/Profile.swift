import Foundation

struct Profile: Codable, Identifiable {
    let id: UUID
    let email: String?
    let fullName: String?
    let phone: String?
    let role: String
    let isActive: Bool
    let loyaltyPoints: Int

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case fullName = "full_name"
        case phone
        case role
        case isActive = "is_active"
        case loyaltyPoints = "loyalty_points"
    }

    var isAdmin: Bool {
        let adminEmails: Set<String> = [
            "alexandrheletskyi@gmail.com"
        ]

        let normalizedEmail = email?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        return role == "admin" || (normalizedEmail.map { adminEmails.contains($0) } ?? false)
    }
}
