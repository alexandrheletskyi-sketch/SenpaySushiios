import SwiftUI
import Supabase
import Observation

struct MainTabView: View {
    @Environment(AuthManager.self) private var auth
    @Environment(CartManager.self) private var cart

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Menu", systemImage: "menucard")
                }

            CartView()
                .tabItem {
                    Label("Koszyk", systemImage: "cart")
                }
                .badge(cart.totalItemsCount > 0 ? cart.totalItemsCount : 0)

            OrdersView()
                .tabItem {
                    Label("Zamówienia", systemImage: "bag")
                }

            if auth.isAdmin {
                AdminProductsView()
                    .tabItem {
                        Label("Admin", systemImage: "slider.horizontal.3")
                    }
            }

            ProfileView()
                .tabItem {
                    Label("Profil", systemImage: "person")
                }
        }
    }
}

private struct OrdersView: View {
    @Environment(AuthManager.self) private var auth
    @State private var viewModel = OrdersViewModel()

    private var currentUserId: String {
        auth.session?.user.id.uuidString ?? ""
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGray6)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Zamówienia")
                            .font(.custom("Unbounded", size: 28))
                            .fontWeight(.bold)
                            .foregroundStyle(.black)

                        Spacer()
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 12)

                    content
                        .padding(.top, 20)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task {
                await viewModel.loadOrders(for: currentUserId)
            }
            .refreshable {
                await viewModel.loadOrders(for: currentUserId)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading {
            VStack {
                Spacer()

                ProgressView()
                    .scaleEffect(1.15)

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 14) {
                Spacer()

                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.red)

                Text("Nie udało się pobrać zamówień")
                    .font(.custom("Unbounded", size: 16))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)

                Text(errorMessage)
                    .font(.custom("Unbounded", size: 10))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)

                Button {
                    Task {
                        await viewModel.loadOrders(for: currentUserId)
                    }
                } label: {
                    Text("Spróbuj ponownie")
                        .font(.custom("Unbounded", size: 12))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 14)
                        .background(Color.black)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else if viewModel.orders.isEmpty {
            VStack(spacing: 18) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 96, height: 96)
                        .shadow(color: .red.opacity(0.2), radius: 14, x: 0, y: 8)

                    Image(systemName: "bag")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 8) {
                    Text("Brak zamówień")
                        .font(.custom("Unbounded", size: 18))
                        .fontWeight(.medium)
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)

                    Text("Tutaj pojawi się historia Twoich zamówień")
                        .font(.custom("Unbounded", size: 11))
                        .foregroundStyle(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .offset(y: -40)

        } else {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 14) {
                    ForEach(viewModel.orders) { order in
                        OrderCardView(order: order)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
    }
}

@MainActor
@Observable
private final class OrdersViewModel {
    var orders: [OrderModel] = []
    var isLoading = false
    var errorMessage: String?

    func loadOrders(for userId: String) async {
        let trimmed = userId.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            orders = []
            errorMessage = "Brak identyfikatora użytkownika"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            var fetchedOrders: [OrderModel] = try await SupabaseManager.shared
                .from("orders")
                .select()
                .eq("user_id", value: trimmed)
                .order("order_number", ascending: false)
                .execute()
                .value

            let fetchedItems: [OrderItemModel] = try await SupabaseManager.shared
                .from("order_items")
                .select()
                .execute()
                .value

            let groupedItems = Dictionary(grouping: fetchedItems, by: \.order_id)

            for index in fetchedOrders.indices {
                fetchedOrders[index].items = groupedItems[fetchedOrders[index].id] ?? []
            }

            orders = fetchedOrders
        } catch {
            orders = []
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}

private struct OrderModel: Identifiable, Codable, Hashable {
    let id: UUID
    let user_id: UUID?
    let order_number: Int64?
    let customer_name: String?
    let customer_phone: String?
    let customer_email: String?
    let fulfillment_type: String?
    let delivery_address: String?
    let comment: String?
    let subtotal_amount: Double?
    let delivery_fee: Double?
    let total_amount: Double?
    let status: String?
    let created_at: String?

    var items: [OrderItemModel] = []

    enum CodingKeys: String, CodingKey {
        case id
        case user_id
        case order_number
        case customer_name
        case customer_phone
        case customer_email
        case fulfillment_type
        case delivery_address
        case comment
        case subtotal_amount
        case delivery_fee
        case total_amount
        case status
        case created_at
    }

    var displayNumber: String {
        if let order_number {
            return "#\(order_number)"
        }
        return "#\(id.uuidString.prefix(6).uppercased())"
    }

    var displayName: String {
        customer_name ?? "Klient"
    }

    var displayPhone: String {
        customer_phone ?? "Brak numeru"
    }

    var displayEmail: String? {
        customer_email
    }

    var displayTotal: Double? {
        total_amount
    }

    var displayStatus: String {
        let raw = status?.trimmingCharacters(in: .whitespacesAndNewlines)
        return raw?.isEmpty == false ? raw! : "new"
    }

    var localizedStatus: String {
        switch displayStatus.lowercased() {
        case "new":
            return "Nowe"
        case "confirmed":
            return "Potwierdzone"
        case "preparing":
            return "W przygotowaniu"
        case "ready":
            return "Gotowe"
        case "completed":
            return "Zakończone"
        case "cancelled":
            return "Anulowane"
        default:
            return displayStatus.capitalized
        }
    }

    var localizedFulfillmentType: String? {
        guard let fulfillment_type else { return nil }

        switch fulfillment_type.lowercased() {
        case "pickup":
            return "Odbiór osobisty"
        case "delivery":
            return "Dostawa"
        default:
            return fulfillment_type.capitalized
        }
    }

    var formattedCreatedAt: String? {
        guard let created_at, !created_at.isEmpty else { return nil }

        let formatterWithFractional = ISO8601DateFormatter()
        formatterWithFractional.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        if let date = formatterWithFractional.date(from: created_at) {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "pl_PL")
            formatter.dateFormat = "dd.MM.yyyy, HH:mm"
            return formatter.string(from: date)
        }

        let fallbackFormatter = ISO8601DateFormatter()
        fallbackFormatter.formatOptions = [.withInternetDateTime]

        if let date = fallbackFormatter.date(from: created_at) {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "pl_PL")
            formatter.dateFormat = "dd.MM.yyyy, HH:mm"
            return formatter.string(from: date)
        }

        return created_at
    }
}

private struct OrderItemModel: Identifiable, Codable, Hashable {
    let id: UUID
    let order_id: UUID
    let product_id: UUID?
    let product_title: String?
    let unit_price: Double?
    let quantity: Int?
    let line_total: Double?
    let created_at: String?

    enum CodingKeys: String, CodingKey {
        case id
        case order_id
        case product_id
        case product_title
        case unit_price
        case quantity
        case line_total
        case created_at
    }

    var displayTitle: String {
        product_title ?? "Produkt"
    }

    var displayQuantity: Int {
        quantity ?? 1
    }

    var displayLineTotal: Double? {
        line_total
    }
}

private struct OrderCardView: View {
    let order: OrderModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Zamówienie \(order.displayNumber)")
                        .font(.custom("Unbounded", size: 13))
                        .foregroundStyle(.black)

                    Text(order.displayName)
                        .font(.custom("Unbounded", size: 15))
                        .foregroundStyle(.black)
                }

                Spacer()

                Text(order.localizedStatus)
                    .font(.custom("Unbounded", size: 10))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color.red.opacity(0.9))
                    .clipShape(Capsule())
            }

            if !order.items.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Zamówiono")
                        .font(.custom("Unbounded", size: 11))
                        .foregroundStyle(.black)

                    ForEach(order.items) { item in
                        HStack(alignment: .top, spacing: 8) {
                            Text("• \(item.displayTitle)")
                                .font(.custom("Unbounded", size: 10))
                                .foregroundStyle(.gray)
                                .multilineTextAlignment(.leading)

                            Spacer(minLength: 8)

                            Text("x\(item.displayQuantity)")
                                .font(.custom("Unbounded", size: 10))
                                .foregroundStyle(.gray)
                        }
                    }
                }
                .padding(.top, 2)
            }

            VStack(alignment: .leading, spacing: 8) {
                if let type = order.localizedFulfillmentType {
                    Label(type, systemImage: "shippingbox")
                        .font(.custom("Unbounded", size: 10))
                        .foregroundStyle(.gray)
                }

                Label(order.displayPhone, systemImage: "phone")
                    .font(.custom("Unbounded", size: 10))
                    .foregroundStyle(.gray)

                if let email = order.displayEmail, !email.isEmpty {
                    Label(email, systemImage: "envelope")
                        .font(.custom("Unbounded", size: 10))
                        .foregroundStyle(.gray)
                }

                if let address = order.delivery_address, !address.isEmpty {
                    Label(address, systemImage: "location")
                        .font(.custom("Unbounded", size: 10))
                        .foregroundStyle(.gray)
                }

                if let comment = order.comment, !comment.isEmpty {
                    Label(comment, systemImage: "text.bubble")
                        .font(.custom("Unbounded", size: 10))
                        .foregroundStyle(.gray)
                }

                if let createdAt = order.formattedCreatedAt {
                    Label(createdAt, systemImage: "calendar")
                        .font(.custom("Unbounded", size: 10))
                        .foregroundStyle(.gray)
                }
            }

            if let total = order.displayTotal {
                Text(String(format: "%.2f zł", total))
                    .font(.custom("Unbounded", size: 14))
                    .foregroundStyle(.black)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 6)
    }
}

private struct ProfileView: View {
    @Environment(AuthManager.self) private var auth

    private var contactTitle: String {
        if let phone = auth.profile?.phone, !phone.isEmpty {
            return "Numer telefonu"
        }
        return "Adres e-mail"
    }

    private var contactValue: String {
        if let phone = auth.profile?.phone, !phone.isEmpty {
            return phone
        }
        if let email = auth.profile?.email, !email.isEmpty {
            return email
        }
        return "Brak danych kontaktowych"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGray6)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Profil")
                            .font(.custom("Unbounded", size: 28))
                            .fontWeight(.bold)
                            .foregroundStyle(.black)
                            .padding(.top, 12)

                        SenpayCardView(points: auth.profile?.loyaltyPoints ?? 100)

                        VStack(alignment: .leading, spacing: 16) {
                            Text(contactTitle)
                                .font(.custom("Unbounded", size: 11))
                                .foregroundStyle(.gray)

                            Text(contactValue)
                                .font(.custom("Unbounded", size: 14))
                                .fontWeight(.medium)
                                .foregroundStyle(.black)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 6)

                        Button {
                            Task {
                                await auth.signOut()
                            }
                        } label: {
                            Text("Wyloguj się")
                                .font(.custom("Unbounded", size: 14))
                                .fontWeight(.medium)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(Color.red)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct SenpayCardView: View {
    let points: Int

    private var formattedPoints: String {
        "\(points)"
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: "#FF363F"),
                                Color(hex: "#FF4469")
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                VStack(alignment: .leading, spacing: 0) {
                    Text("SENPAY KARTA")
                        .font(.custom("Unbounded", size: 16))
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.92)

                    Spacer()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("TWOJE PUNKTY:")
                            .font(.custom("Unbounded", size: 14))
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)

                        Text("\(formattedPoints)\nPUNKTOW")
                            .font(.custom("Unbounded", size: 18))
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(width: geo.size.width * 0.56, alignment: .leading)
                .frame(maxHeight: .infinity, alignment: .leading)
                .padding(.leading, 28)
                .padding(.top, 24)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)

                Image("present")
                    .resizable()
                    .scaledToFit()
                    .frame(width: geo.size.width * 0.52)
                    .position(
                        x: geo.size.width * 0.77,
                        y: geo.size.height * 0.47
                    )
            }
        }
        .frame(height: 210)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 6)
    }
}

private extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (
                255,
                (int >> 8) * 17,
                (int >> 4 & 0xF) * 17,
                (int & 0xF) * 17
            )
        case 6:
            (a, r, g, b) = (
                255,
                int >> 16,
                int >> 8 & 0xFF,
                int & 0xFF
            )
        case 8:
            (a, r, g, b) = (
                int >> 24,
                int >> 16 & 0xFF,
                int >> 8 & 0xFF,
                int & 0xFF
            )
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
