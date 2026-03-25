import Foundation

struct AdminCategory: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let slug: String
}
