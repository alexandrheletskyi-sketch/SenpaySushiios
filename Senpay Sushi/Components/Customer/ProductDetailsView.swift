import SwiftUI

struct ProductDetailsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(CartManager.self) private var cart

    let product: Product

    @State private var quantity: Int = 1
    @State private var isAllergensExpanded = false

    private let heroHeight: CGFloat = 300

    private var totalPrice: Double {
        Double(quantity) * product.price
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    topBar
                    heroImage
                    productInfo
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 170)
            }

            bottomActionCard
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
        }
        .background(Color(.systemGray6).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var topBar: some View {
        ZStack {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.black)
                        .frame(width: 54, height: 54)
                        .background(Color.white)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Spacer()
            }

            Text("Produkt")
                .font(AppFont.semibold(16))
                .foregroundStyle(.black)
        }
    }

    private var heroImage: some View {
        GeometryReader { geo in
            ZStack {
                Color.white

                if let imageURL = product.imageURL,
                   let url = URL(string: imageURL),
                   !imageURL.isEmpty {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            ZStack {
                                Color.white
                                ProgressView()
                            }
                            .frame(width: geo.size.width, height: geo.size.height)

                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()

                        case .failure:
                            placeholderImage(width: geo.size.width, height: geo.size.height)

                        @unknown default:
                            placeholderImage(width: geo.size.width, height: geo.size.height)
                        }
                    }
                } else {
                    placeholderImage(width: geo.size.width, height: geo.size.height)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .clipped()
        }
        .frame(height: heroHeight)
    }

    private func placeholderImage(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Color.white

            Image(systemName: "photo")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
    }

    private var productInfo: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Text(product.title)
                    .font(AppFont.bold(24))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.leading)

                if let shortDescription = product.shortDescription,
                   !shortDescription.isEmpty {
                    Text(shortDescription)
                        .font(AppFont.regular(13))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Text(priceText(product.price))
                    .font(AppFont.bold(18))
                    .foregroundStyle(.black)
            }

            if product.weightGrams != nil || product.piecesCount != nil {
                HStack(spacing: 12) {
                    if let grams = product.weightGrams {
                        HStack(spacing: 6) {
                            Image(systemName: "scalemass")
                                .font(.system(size: 13, weight: .medium))

                            Text("Waga: \(grams) g")
                                .font(AppFont.regular(13))
                        }
                        .foregroundStyle(.secondary)
                    }

                    if let pieces = product.piecesCount {
                        Text("\(pieces) szt.")
                            .font(AppFont.regular(13))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Opis")
                    .font(AppFont.semibold(15))
                    .foregroundStyle(.black)

                if let description = product.description,
                   !description.isEmpty {
                    Text(description)
                        .font(AppFont.regular(13))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                } else {
                    Text("Brak opisu produktu")
                        .font(AppFont.regular(13))
                        .foregroundStyle(.secondary)
                }
            }

            allergensSection
        }
    }

    private var allergensSection: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isAllergensExpanded.toggle()
                }
            } label: {
                HStack {
                    Text("Tabela alergenów")
                        .font(AppFont.regular(14))
                        .foregroundStyle(.secondary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isAllergensExpanded ? 90 : 0))
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)

            if isAllergensExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Brak szczegółowych danych o alergenach")
                        .font(AppFont.regular(13))
                        .foregroundStyle(.secondary)
                        .padding(.top, 10)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var bottomActionCard: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ilość")
                        .font(AppFont.regular(14))
                        .foregroundStyle(.secondary)

                    quantityControl
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 10) {
                    Text("Razem:")
                        .font(AppFont.regular(14))
                        .foregroundStyle(.secondary)

                    Text(priceText(totalPrice))
                        .font(AppFont.bold(22))
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.trailing)
                }
            }

            Button {
                guard quantity > 0 else { return }
                for _ in 0..<quantity {
                    cart.add(product)
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "bag")
                        .font(.system(size: 16, weight: .semibold))

                    Text("Dodaj do koszyka")
                        .font(AppFont.semibold(16))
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
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 8)
    }

    private var quantityControl: some View {
        HStack(spacing: 16) {
            Button {
                if quantity > 1 {
                    quantity -= 1
                }
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(width: 50, height: 50)
                    .background(Color(.systemGray5))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            Text("\(quantity)")
                .font(AppFont.semibold(18))
                .foregroundStyle(.black)
                .frame(minWidth: 20)

            Button {
                quantity += 1
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(Color.red)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private func priceText(_ value: Double) -> String {
        String(format: "%.2f zł", value)
    }
}
