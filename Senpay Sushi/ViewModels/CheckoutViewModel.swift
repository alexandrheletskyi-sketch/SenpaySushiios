import Foundation
import Observation
import Supabase
import PostgREST
import Auth

struct PickupSlot: Identifiable, Hashable {
    var id: String { time }
    let time: String
    let isAvailable: Bool
    let currentOrders: Int
    let maxOrders: Int
}

struct SlotOrderRow: Decodable {
    let pickupDate: String?
    let pickupTime: String?

    enum CodingKeys: String, CodingKey {
        case pickupDate = "pickup_date"
        case pickupTime = "pickup_time"
    }
}

struct BusinessHoursRow: Decodable {
    let weekday: Int
    let openTime: String?
    let closeTime: String?
    let isClosed: Bool

    enum CodingKeys: String, CodingKey {
        case weekday
        case openTime = "open_time"
        case closeTime = "close_time"
        case isClosed = "is_closed"
    }
}

@MainActor
@Observable
final class CheckoutViewModel {
    var customerName = ""
    var customerPhone = ""
    var customerEmail = ""
    var deliveryAddress = ""
    var comment = ""

    var fulfillmentType: FulfillmentType = .pickup
    var pickupOption: PickupOption = .asSoonAsPossible
    var selectedPickupDate = Date()
    var selectedPickupTime: String?

    var chopsticksCount: Int = 1
    var acceptedTerms = false

    var availableSlots: [PickupSlot] = []
    var isLoadingSlots = false

    var isSubmitting = false
    var errorMessage: String?
    var successMessage: String?

    let slotCapacity = 5

    func loadSlots() async {
        isLoadingSlots = true
        errorMessage = nil
        defer { isLoadingSlots = false }

        do {
            let dateString = Self.dateFormatter.string(from: selectedPickupDate)
            let weekday = Self.databaseWeekday(from: selectedPickupDate)

            let hoursRows: [BusinessHoursRow] = try await SupabaseManager.shared
                .from("business_hours")
                .select("weekday, open_time, close_time, is_closed")
                .eq("weekday", value: weekday)
                .limit(1)
                .execute()
                .value

            guard let hours = hoursRows.first else {
                availableSlots = []
                selectedPickupTime = nil
                errorMessage = "Brak ustawionych godzin pracy dla tego dnia"
                return
            }

            guard !hours.isClosed else {
                availableSlots = []
                selectedPickupTime = nil
                return
            }

            guard let openTime = hours.openTime,
                  let closeTime = hours.closeTime else {
                availableSlots = []
                selectedPickupTime = nil
                errorMessage = "Nieprawidłowe godziny pracy lokalu"
                return
            }

            let generatedTimes = Self.generateHourSlots(
                openTime: openTime,
                closeTime: closeTime
            )

            let orders: [SlotOrderRow] = try await SupabaseManager.shared
                .from("orders")
                .select("pickup_date, pickup_time")
                .eq("pickup_date", value: dateString)
                .in("status", values: ["new"])
                .execute()
                .value

            let grouped = Dictionary(grouping: orders.compactMap(\.pickupTime), by: { $0 })

            availableSlots = generatedTimes.map { time in
                let count = grouped[time]?.count ?? 0
                return PickupSlot(
                    time: time,
                    isAvailable: count < slotCapacity,
                    currentOrders: count,
                    maxOrders: slotCapacity
                )
            }

            if pickupOption == .asSoonAsPossible {
                selectedPickupTime = availableSlots.first(where: { $0.isAvailable })?.time
            } else if let selectedPickupTime {
                let stillAvailable = availableSlots.contains {
                    $0.time == selectedPickupTime && $0.isAvailable
                }
                if !stillAvailable {
                    self.selectedPickupTime = nil
                }
            }
        } catch {
            availableSlots = []
            selectedPickupTime = nil
            errorMessage = error.localizedDescription
            print("Load slots error:", error)
        }
    }

    func selectSpecificSlot(_ time: String) {
        guard let slot = availableSlots.first(where: { $0.time == time }),
              slot.isAvailable else { return }

        pickupOption = .specificTime
        selectedPickupTime = time
    }

    func submitOrder(
        cart: CartManager,
        auth: AuthManager
    ) async {
        guard !cart.items.isEmpty else {
            errorMessage = "Koszyk jest pusty"
            return
        }

        guard !customerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Wpisz imię"
            return
        }

        guard !customerPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Wpisz numer telefonu"
            return
        }

        guard acceptedTerms else {
            errorMessage = "Zaakceptuj regulamin i politykę prywatności"
            return
        }

        let finalPickupTime: String?
        switch pickupOption {
        case .asSoonAsPossible:
            finalPickupTime = availableSlots.first(where: { $0.isAvailable })?.time
        case .specificTime:
            finalPickupTime = selectedPickupTime
        }

        guard let finalPickupTime else {
            errorMessage = "Brak dostępnych godzin odbioru"
            return
        }

        isSubmitting = true
        errorMessage = nil
        successMessage = nil
        defer { isSubmitting = false }

        do {
            let dateString = Self.dateFormatter.string(from: selectedPickupDate)
            let weekday = Self.databaseWeekday(from: selectedPickupDate)

            let hoursRows: [BusinessHoursRow] = try await SupabaseManager.shared
                .from("business_hours")
                .select("weekday, open_time, close_time, is_closed")
                .eq("weekday", value: weekday)
                .limit(1)
                .execute()
                .value

            guard let hours = hoursRows.first,
                  !hours.isClosed,
                  let openTime = hours.openTime,
                  let closeTime = hours.closeTime else {
                errorMessage = "Lokal jest zamknięty w tym dniu"
                await loadSlots()
                return
            }

            let validTimes = Self.generateHourSlots(
                openTime: openTime,
                closeTime: closeTime
            )

            guard validTimes.contains(finalPickupTime) else {
                errorMessage = "Wybrana godzina nie jest dostępna"
                await loadSlots()
                return
            }

            let latestRows: [SlotOrderRow] = try await SupabaseManager.shared
                .from("orders")
                .select("pickup_date, pickup_time")
                .eq("pickup_date", value: dateString)
                .eq("pickup_time", value: finalPickupTime)
                .in("status", values: ["new"])
                .execute()
                .value

            guard latestRows.count < slotCapacity else {
                errorMessage = "Wybrana godzina nie jest już dostępna"
                await loadSlots()
                return
            }

            let trimmedComment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
            let enrichedComment = buildComment(baseComment: trimmedComment)

            let orderPayload = OrderInsertPayload(
                userID: auth.session?.user.id,
                customerName: customerName.trimmingCharacters(in: .whitespacesAndNewlines),
                customerPhone: customerPhone.trimmingCharacters(in: .whitespacesAndNewlines),
                customerEmail: customerEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? nil
                    : customerEmail.trimmingCharacters(in: .whitespacesAndNewlines),
                fulfillmentType: FulfillmentType.pickup.rawValue,
                deliveryAddress: nil,
                comment: enrichedComment,
                subtotalAmount: cart.totalAmount,
                deliveryFee: 0,
                totalAmount: cart.totalAmount,
                status: "new",
                pickupDate: dateString,
                pickupTime: finalPickupTime,
                pickupOption: pickupOption.rawValue
            )

            let createdOrder: CreatedOrderResponse = try await SupabaseManager.shared
                .from("orders")
                .insert(orderPayload)
                .select("id")
                .single()
                .execute()
                .value

            let itemsPayload = cart.items.map { item in
                OrderItemInsertPayload(
                    orderID: createdOrder.id,
                    productID: item.product.id,
                    productTitle: item.product.title,
                    unitPrice: item.product.price,
                    quantity: item.quantity,
                    lineTotal: item.totalPrice
                )
            }

            _ = try await SupabaseManager.shared
                .from("order_items")
                .insert(itemsPayload)
                .execute()

            cart.clear()
            successMessage = "Zamówienie zostało złożone pomyślnie"

            customerName = ""
            customerPhone = ""
            customerEmail = ""
            deliveryAddress = ""
            comment = ""
            selectedPickupTime = nil
            pickupOption = .asSoonAsPossible
            acceptedTerms = false

            await loadSlots()
        } catch {
            errorMessage = error.localizedDescription
            print("Checkout submit error:", error)
        }
    }

    private func buildComment(baseComment: String) -> String? {
        var lines: [String] = []
        lines.append("Pałeczki: \(chopsticksCount)")

        if !baseComment.isEmpty {
            lines.append(baseComment)
        }

        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    static func databaseWeekday(from date: Date) -> Int {
        let swiftWeekday = Calendar.current.component(.weekday, from: date)
        return swiftWeekday - 1
    }

    static func generateHourSlots(openTime: String, closeTime: String) -> [String] {
        guard
            let openHour = Int(openTime.prefix(2)),
            let closeHour = Int(closeTime.prefix(2))
        else {
            return []
        }

        let closeHasMinutes = closeTime.suffix(2) != "00"
        let lastHour = closeHasMinutes ? closeHour : max(closeHour - 1, openHour - 1)

        guard openHour <= lastHour else { return [] }

        return (openHour...lastHour).map { hour in
            String(format: "%02d:00", hour)
        }
    }

    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

enum PickupOption: String, CaseIterable, Identifiable {
    case asSoonAsPossible
    case specificTime

    var id: String { rawValue }
}
