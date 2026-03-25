import Foundation

enum FulfillmentType: String, CaseIterable, Identifiable {
    case pickup
    case delivery

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pickup:
            return "Pickup"
        case .delivery:
            return "Delivery"
        }
    }
}
