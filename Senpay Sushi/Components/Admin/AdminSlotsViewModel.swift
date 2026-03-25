import Foundation
import Observation
import Supabase

struct AdminBusinessHoursRow: Decodable {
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

struct BusinessDayOverrideRow: Identifiable, Decodable {
    let id: UUID
    let overrideDate: String
    let openTime: String?
    let closeTime: String?
    let isClosed: Bool
    let ordersEnabled: Bool
    let note: String?

    enum CodingKeys: String, CodingKey {
        case id
        case overrideDate = "override_date"
        case openTime = "open_time"
        case closeTime = "close_time"
        case isClosed = "is_closed"
        case ordersEnabled = "orders_enabled"
        case note
    }
}

struct PickupSlotOverrideRow: Identifiable, Decodable, Hashable {
    let id: UUID
    let slotDate: String
    let slotTime: String
    let isEnabled: Bool
    let maxOrders: Int?
    let forcedPriority: Int?
    let note: String?

    enum CodingKeys: String, CodingKey {
        case id
        case slotDate = "slot_date"
        case slotTime = "slot_time"
        case isEnabled = "is_enabled"
        case maxOrders = "max_orders"
        case forcedPriority = "forced_priority"
        case note
    }
}

struct SlotOrderCountRow: Decodable {
    let pickupTime: String?

    enum CodingKeys: String, CodingKey {
        case pickupTime = "pickup_time"
    }
}

struct AdminDayState {
    var openTime: String?
    var closeTime: String?
    var isClosed: Bool
    var ordersEnabled: Bool
    var note: String?
    var hasOverride: Bool
}

struct AdminManagedSlot: Identifiable, Hashable {
    var id: String { time }
    let time: String
    let isEnabled: Bool
    let currentOrders: Int
    let maxOrders: Int
    let forcedPriority: Int?
    let note: String?

    var isFull: Bool {
        currentOrders >= maxOrders
    }
}

struct SaveDaySettingsInput {
    let date: Date
    let openTime: String?
    let closeTime: String?
    let isClosed: Bool
    let ordersEnabled: Bool
    let note: String?
}

struct SaveSlotSettingsInput {
    let date: Date
    let time: String
    let isEnabled: Bool
    let maxOrders: Int?
    let forcedPriority: Int?
    let note: String?
}

private struct DayOverrideUpsertPayload: Encodable {
    let override_date: String
    let open_time: String?
    let close_time: String?
    let is_closed: Bool
    let orders_enabled: Bool
    let note: String?
}

private struct SlotOverrideUpsertPayload: Encodable {
    let slot_date: String
    let slot_time: String
    let is_enabled: Bool
    let max_orders: Int?
    let forced_priority: Int?
    let note: String?
}

@MainActor
@Observable
final class AdminSlotsViewModel {
    static let supabase = SupabaseManager.shared

    var selectedDate = Date()
    var slots: [AdminManagedSlot] = []
    var dayState = AdminDayState(
        openTime: nil,
        closeTime: nil,
        isClosed: false,
        ordersEnabled: true,
        note: nil,
        hasOverride: false
    )

    var isLoading = false
    var errorMessage: String?

    var dayHoursDescription: String {
        if dayState.isClosed {
            return "Lokal zamknięty"
        }

        guard let openTime = dayState.openTime,
              let closeTime = dayState.closeTime else {
            return "Brak ustawionych godzin"
        }

        return "Godziny pracy: \(openTime.prefix(5)) - \(closeTime.prefix(5))"
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let dateString = Self.dateFormatter.string(from: selectedDate)
            let weekday = Self.databaseWeekday(from: selectedDate)

            let businessHoursRows: [AdminBusinessHoursRow] = try await Self.supabase
                .from("business_hours")
                .select("weekday, open_time, close_time, is_closed")
                .eq("weekday", value: weekday)
                .limit(1)
                .execute()
                .value

            let overrideRows: [BusinessDayOverrideRow] = try await Self.supabase
                .from("business_day_overrides")
                .select("id, override_date, open_time, close_time, is_closed, orders_enabled, note")
                .eq("override_date", value: dateString)
                .limit(1)
                .execute()
                .value

            guard let businessHours = businessHoursRows.first else {
                dayState = AdminDayState(
                    openTime: nil,
                    closeTime: nil,
                    isClosed: true,
                    ordersEnabled: false,
                    note: "Brak konfiguracji business_hours",
                    hasOverride: false
                )
                slots = []
                return
            }

            if let override = overrideRows.first {
                dayState = AdminDayState(
                    openTime: override.openTime ?? businessHours.openTime,
                    closeTime: override.closeTime ?? businessHours.closeTime,
                    isClosed: override.isClosed,
                    ordersEnabled: override.ordersEnabled,
                    note: override.note,
                    hasOverride: true
                )
            } else {
                dayState = AdminDayState(
                    openTime: businessHours.openTime,
                    closeTime: businessHours.closeTime,
                    isClosed: businessHours.isClosed,
                    ordersEnabled: true,
                    note: nil,
                    hasOverride: false
                )
            }

            guard !dayState.isClosed,
                  let openTime = dayState.openTime,
                  let closeTime = dayState.closeTime else {
                slots = []
                return
            }

            let generatedTimes = Self.generateHourSlots(openTime: openTime, closeTime: closeTime)

            let overrideSlotRows: [PickupSlotOverrideRow] = try await Self.supabase
                .from("pickup_slot_overrides")
                .select("id, slot_date, slot_time, is_enabled, max_orders, forced_priority, note")
                .eq("slot_date", value: dateString)
                .execute()
                .value

            let orderRows: [SlotOrderCountRow] = try await Self.supabase
                .from("orders")
                .select("pickup_time")
                .eq("pickup_date", value: dateString)
                .in("status", values: ["new"])
                .execute()
                .value

            let orderGroups = Dictionary(grouping: orderRows.compactMap(\.pickupTime), by: { $0 })
            let overrideMap = Dictionary(uniqueKeysWithValues: overrideSlotRows.map { ($0.slotTime, $0) })

            let merged = generatedTimes.map { time -> AdminManagedSlot in
                let override = overrideMap[time]
                let currentOrders = orderGroups[time]?.count ?? 0

                return AdminManagedSlot(
                    time: time,
                    isEnabled: override?.isEnabled ?? dayState.ordersEnabled,
                    currentOrders: currentOrders,
                    maxOrders: override?.maxOrders ?? 5,
                    forcedPriority: override?.forcedPriority,
                    note: override?.note
                )
            }

            slots = merged.sorted { lhs, rhs in
                switch (lhs.forcedPriority, rhs.forcedPriority) {
                case let (l?, r?):
                    if l != r { return l < r }
                    return lhs.time < rhs.time
                case (_?, nil):
                    return true
                case (nil, _?):
                    return false
                case (nil, nil):
                    return lhs.time < rhs.time
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            slots = []
        }
    }

    func saveDaySettings(_ input: SaveDaySettingsInput) async {
        do {
            let payload = DayOverrideUpsertPayload(
                override_date: Self.dateFormatter.string(from: input.date),
                open_time: input.isClosed ? nil : normalizedTime(input.openTime),
                close_time: input.isClosed ? nil : normalizedTime(input.closeTime),
                is_closed: input.isClosed,
                orders_enabled: input.ordersEnabled,
                note: cleanedText(input.note)
            )

            try await Self.supabase
                .from("business_day_overrides")
                .upsert(payload, onConflict: "override_date")
                .execute()

            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveSlotSettings(_ input: SaveSlotSettingsInput) async {
        do {
            let payload = SlotOverrideUpsertPayload(
                slot_date: Self.dateFormatter.string(from: input.date),
                slot_time: input.time,
                is_enabled: input.isEnabled,
                max_orders: input.maxOrders,
                forced_priority: input.forcedPriority,
                note: cleanedText(input.note)
            )

            try await Self.supabase
                .from("pickup_slot_overrides")
                .upsert(payload, onConflict: "slot_date,slot_time")
                .execute()

            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func normalizedTime(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return nil }

        if trimmed.count == 5 {
            return "\(trimmed):00"
        }
        return trimmed
    }

    private func cleanedText(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return nil }
        return trimmed
    }

    static func databaseWeekday(from date: Date) -> Int {
        Calendar.current.component(.weekday, from: date) - 1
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
