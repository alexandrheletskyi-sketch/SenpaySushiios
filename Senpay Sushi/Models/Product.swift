import Foundation

struct Product: Codable, Identifiable, Hashable {
    let id: UUID
    let categoryID: UUID
    let title: String
    let slug: String?
    let shortDescription: String?
    let description: String?
    let price: Double
    let oldPrice: Double?
    let imageURL: String?
    let weightGrams: Int?
    let piecesCount: Int?
    let sortOrder: Int
    let isActive: Bool
    let inStock: Bool
    let isFeatured: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case categoryID = "category_id"
        case title
        case slug
        case shortDescription = "short_description"
        case description
        case price
        case oldPrice = "old_price"
        case imageURL = "image_url"
        case weightGrams = "weight_grams"
        case piecesCount = "pieces_count"
        case sortOrder = "sort_order"
        case isActive = "is_active"
        case inStock = "in_stock"
        case isFeatured = "is_featured"
    }
}
