import Foundation

struct OrderItemInsertPayload: Encodable {
    let orderID: UUID
    let productID: UUID?
    let productTitle: String
    let unitPrice: Double
    let quantity: Int
    let lineTotal: Double

    enum CodingKeys: String, CodingKey {
        case orderID = "order_id"
        case productID = "product_id"
        case productTitle = "product_title"
        case unitPrice = "unit_price"
        case quantity
        case lineTotal = "line_total"
    }
}
