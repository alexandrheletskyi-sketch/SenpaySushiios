import Foundation
import Observation
import Supabase
import PostgREST

@MainActor
@Observable
final class CreateProductViewModel {
    var title = ""
    var shortDescription = ""
    var description = ""
    var price = ""
    var oldPrice = ""
    var weightGrams = ""
    var piecesCount = ""
    var sortOrder = ""
    var isActive = true
    var inStock = true
    var isFeatured = false

    var categories: [AdminCategory] = []
    var selectedCategoryID: UUID?

    var isLoadingCategories = false
    var isSaving = false
    var errorMessage: String?
    var successMessage: String?

    func loadCategories() async {
        isLoadingCategories = true
        errorMessage = nil
        defer { isLoadingCategories = false }

        do {
            let categories: [AdminCategory] = try await SupabaseManager.shared
                .from("categories")
                .select("id,name,slug")
                .order("sort_order", ascending: true)
                .execute()
                .value

            self.categories = categories

            if selectedCategoryID == nil {
                selectedCategoryID = categories.first?.id
            }
        } catch {
            errorMessage = error.localizedDescription
            print("Load categories error:", error)
        }
    }

    func save() async -> Bool {
        errorMessage = nil
        successMessage = nil

        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            errorMessage = "Enter product title"
            return false
        }

        guard let selectedCategoryID else {
            errorMessage = "Select category"
            return false
        }

        guard let parsedPrice = Double(price.replacingOccurrences(of: ",", with: ".")) else {
            errorMessage = "Enter valid price"
            return false
        }

        let parsedOldPrice = Double(oldPrice.replacingOccurrences(of: ",", with: "."))
        let parsedWeight = Int(weightGrams)
        let parsedPieces = Int(piecesCount)
        let parsedSortOrder = Int(sortOrder) ?? 0

        isSaving = true
        defer { isSaving = false }

        do {
            let payload = CreateProductPayload(
                categoryID: selectedCategoryID,
                title: trimmedTitle,
                slug: makeSlug(from: trimmedTitle),
                shortDescription: shortDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : shortDescription.trimmingCharacters(in: .whitespacesAndNewlines),
                description: description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : description.trimmingCharacters(in: .whitespacesAndNewlines),
                price: parsedPrice,
                oldPrice: parsedOldPrice,
                imageURL: nil,
                weightGrams: parsedWeight,
                piecesCount: parsedPieces,
                sortOrder: parsedSortOrder,
                isActive: isActive,
                inStock: inStock,
                isFeatured: isFeatured
            )

            _ = try await SupabaseManager.shared
                .from("products")
                .insert(payload)
                .execute()

            successMessage = "Product created successfully"
            resetFields(keeping: selectedCategoryID)
            return true
        } catch {
            errorMessage = error.localizedDescription
            print("Create product error:", error)
            return false
        }
    }

    private func resetFields(keeping categoryID: UUID?) {
        title = ""
        shortDescription = ""
        description = ""
        price = ""
        oldPrice = ""
        weightGrams = ""
        piecesCount = ""
        sortOrder = ""
        isActive = true
        inStock = true
        isFeatured = false
        selectedCategoryID = categoryID
    }

    private func makeSlug(from text: String) -> String {
        let latin = text.applyingTransform(.toLatin, reverse: false) ?? text
        let folded = latin.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let lowercased = folded.lowercased()

        let allowed = lowercased.map { char -> Character in
            if char.isLetter || char.isNumber {
                return char
            } else {
                return "-"
            }
        }

        let raw = String(allowed)
        let collapsed = raw.replacingOccurrences(of: "-+", with: "-", options: .regularExpression)
        return collapsed.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}
