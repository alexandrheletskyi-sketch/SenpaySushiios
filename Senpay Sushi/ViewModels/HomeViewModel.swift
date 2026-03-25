import Foundation
import Observation
import Supabase
import PostgREST

@MainActor
@Observable
final class HomeViewModel {
    var categories: [Category] = []
    var products: [Product] = []
    var isLoading = false
    var errorMessage: String?

    var selectedCategoryID: UUID?

    var filteredProducts: [Product] {
        let base = products.sorted { $0.sortOrder < $1.sortOrder }

        guard let selectedCategoryID else { return base }
        return base.filter { $0.categoryID == selectedCategoryID }
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let categoriesTask: [Category] = SupabaseManager.shared
                .from("categories")
                .select()
                .order("sort_order", ascending: true)
                .execute()
                .value

            async let productsTask: [Product] = SupabaseManager.shared
                .from("products")
                .select()
                .order("sort_order", ascending: true)
                .execute()
                .value

            let (categories, products) = try await (categoriesTask, productsTask)

            self.categories = categories
            self.products = products
            self.selectedCategoryID = nil
        } catch {
            errorMessage = error.localizedDescription
            print("Home load error:", error)
        }
    }

    func selectAll() {
        selectedCategoryID = nil
    }

    func selectCategory(_ id: UUID) {
        selectedCategoryID = id
    }
}
