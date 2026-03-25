import Foundation

struct OrderInsertPayload: Encodable {
    let userID: UUID?
    let customerName: String
    let customerPhone: String
    let customerEmail: String?
    let fulfillmentType: String
    let deliveryAddress: String?
    let comment: String?
    let subtotalAmount: Double
    let deliveryFee: Double
    let totalAmount: Double
    let status: String
    let pickupDate: String?
    let pickupTime: String?
    let pickupOption: String?

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case customerName = "customer_name"
        case customerPhone = "customer_phone"
        case customerEmail = "customer_email"
        case fulfillmentType = "fulfillment_type"
        case deliveryAddress = "delivery_address"
        case comment
        case subtotalAmount = "subtotal_amount"
        case deliveryFee = "delivery_fee"
        case totalAmount = "total_amount"
        case status
        case pickupDate = "pickup_date"
        case pickupTime = "pickup_time"
        case pickupOption = "pickup_option"
    }
}
