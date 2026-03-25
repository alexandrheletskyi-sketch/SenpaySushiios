import Foundation
import Observation
import Supabase

struct AdminProductCategoryRow: Decodable, Hashable {
    let name: String
}

struct AdminProductRow: Identifiable, Decodable, Hashable {
    let id: UUID
    let title: String
    let price: Double
    let isActive: Bool
    let inStock: Bool
    let isReward: Bool
    let rewardPoints: Int?
    let rewardIsActive: Bool
    let imageURL: String?
    let category: AdminProductCategoryRow?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case price
        case isActive = "is_active"
        case inStock = "in_stock"
        case isReward = "is_reward"
        case rewardPoints = "reward_points"
        case rewardIsActive = "reward_is_active"
        case imageURL = "image_url"
        case category
    }
}

struct RewardUpdatePayload: Encodable {
    let is_reward: Bool
    let reward_points: Int?
    let reward_is_active: Bool
}

@MainActor
@Observable
final class AdminProductsViewModel {
    static let supabase = SupabaseManager.shared

    var products: [AdminProductRow] = []
    var isLoading = false
    var errorMessage: String?

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let response: [AdminProductRow] = try await Self.supabase
                .from("products")
                .select("""
                    id,
                    title,
                    price,
                    is_active,
                    in_stock,
                    is_reward,
                    reward_points,
                    reward_is_active,
                    image_url,
                    category:categories(name)
                """)
                .order("created_at", ascending: false)
                .execute()
                .value

            products = response
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    static func updateReward(
        productId: UUID,
        isReward: Bool,
        rewardPoints: Int?,
        rewardIsActive: Bool
    ) async throws {
        let payload = RewardUpdatePayload(
            is_reward: isReward,
            reward_points: rewardPoints,
            reward_is_active: rewardIsActive
        )

        try await supabase
            .from("products")
            .update(payload)
            .eq("id", value: productId.uuidString)
            .execute()
    }
}
