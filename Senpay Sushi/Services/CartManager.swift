import Foundation
import Observation

@MainActor
@Observable
final class CartManager {
    static let shared = CartManager()

    var items: [CartItem] = []

    private init() {}

    var totalItemsCount: Int {
        items.reduce(0) { $0 + $1.quantity }
    }

    var totalAmount: Double {
        items.reduce(0) { $0 + $1.totalPrice }
    }

    func add(_ product: Product) {
        if let index = items.firstIndex(where: { $0.product.id == product.id }) {
            items[index].quantity += 1
        } else {
            items.append(CartItem(product: product, quantity: 1))
        }
    }

    func removeOne(_ product: Product) {
        guard let index = items.firstIndex(where: { $0.product.id == product.id }) else { return }

        if items[index].quantity > 1 {
            items[index].quantity -= 1
        } else {
            items.remove(at: index)
        }
    }

    func quantity(for product: Product) -> Int {
        items.first(where: { $0.product.id == product.id })?.quantity ?? 0
    }

    func increase(_ item: CartItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].quantity += 1
    }

    func decrease(_ item: CartItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }

        if items[index].quantity > 1 {
            items[index].quantity -= 1
        } else {
            items.remove(at: index)
        }
    }

    func remove(_ item: CartItem) {
        items.removeAll { $0.id == item.id }
    }

    func clear() {
        items.removeAll()
    }
}
