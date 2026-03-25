import SwiftUI

struct CartView: View {
    @Environment(CartManager.self) private var cart

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGray6)
                    .ignoresSafeArea()

                if cart.items.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 0) {
                        header

                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 14) {
                                ForEach(cart.items) { item in
                                    cartItemCard(item)
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 10)
                            .padding(.bottom, 140)
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !cart.items.isEmpty {
                    checkoutBar
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        ZStack {
            Text("Koszyk")
                .font(.custom("Unbounded", size: 18))
                .fontWeight(.semibold)
                .foregroundStyle(.black)

            HStack {
                Spacer()

                if !cart.items.isEmpty {
                    Text("\(cart.items.count)")
                        .font(.custom("Unbounded", size: 11))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.red)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.red)
                    .frame(width: 96, height: 96)
                    .shadow(color: .red.opacity(0.22), radius: 14, x: 0, y: 8)

                Image(systemName: "cart")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.white)
            }

            VStack(spacing: 8) {
                Text("Koszyk jest pusty")
                    .font(.custom("Unbounded", size: 18))
                    .fontWeight(.medium)
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)

                Text("Dodaj produkty z menu, aby złożyć zamówienie")
                    .font(.custom("Unbounded", size: 11))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .padding(24)
    }

    private func cartItemCard(_ item: CartItem) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                productImage(for: item)

                VStack(alignment: .leading, spacing: 8) {
                    Text(item.product.title)
                        .font(.custom("Unbounded", size: 14))
                        .fontWeight(.medium)
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)

                    Text("Cena: \(priceText(item.product.price))")
                        .font(.custom("Unbounded", size: 10))
                        .foregroundStyle(.gray)

                    Text("Razem: \(priceText(item.totalPrice))")
                        .font(.custom("Unbounded", size: 11))
                        .fontWeight(.medium)
                        .foregroundStyle(.black)
                }

                Spacer()

                Button {
                    cart.remove(item)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.red)
                        .frame(width: 38, height: 38)
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }

            HStack {
                quantityControl(for: item)
                Spacer()
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 6)
    }

    private func productImage(for item: CartItem) -> some View {
        Group {
            if let imageURL = item.product.imageURL,
               let url = URL(string: imageURL),
               !imageURL.isEmpty {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color(.systemGray5))
                            .overlay {
                                ProgressView()
                            }

                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()

                    case .failure:
                        imagePlaceholder

                    @unknown default:
                        imagePlaceholder
                    }
                }
            } else {
                imagePlaceholder
            }
        }
        .frame(width: 84, height: 84)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var imagePlaceholder: some View {
        RoundedRectangle(cornerRadius: 18)
            .fill(Color(.systemGray5))
            .overlay {
                Image(systemName: "photo")
                    .font(.system(size: 22))
                    .foregroundStyle(.secondary)
            }
    }

    private func quantityControl(for item: CartItem) -> some View {
        HStack(spacing: 14) {
            Button {
                cart.decrease(item)
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(width: 42, height: 42)
                    .background(Color(.systemGray5))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            Text("\(item.quantity)")
                .font(.custom("Unbounded", size: 14))
                .fontWeight(.medium)
                .foregroundStyle(.black)
                .frame(minWidth: 24)

            Button {
                cart.increase(item)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.red)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var checkoutBar: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Do zapłaty")
                            .font(.custom("Unbounded", size: 11))
                            .foregroundStyle(.gray)

                        Text(priceText(cart.totalAmount))
                            .font(.custom("Unbounded", size: 20))
                            .fontWeight(.bold)
                            .foregroundStyle(.black)
                    }

                    Spacer()
                }

                NavigationLink {
                    CheckoutView()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "bag")
                            .font(.system(size: 16, weight: .semibold))

                        Text("Przejdź do zamówienia")
                            .font(.custom("Unbounded", size: 14))
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Color.red)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 30))
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 10)
        }
        .background(Color(.systemGray6))
    }

    private func priceText(_ value: Double) -> String {
        String(format: "%.2f zł", value)
    }
}
