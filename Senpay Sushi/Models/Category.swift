import Foundation

struct Category: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let slug: String
    let imageURL: String?
    let sortOrder: Int
    let isActive: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case slug
        case imageURL = "image_url"
        case sortOrder = "sort_order"
        case isActive = "is_active"
    }
}
