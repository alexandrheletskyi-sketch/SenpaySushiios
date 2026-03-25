import SwiftUI

struct ProductCardView: View {
    @Environment(CartManager.self) private var cart
    let product: Product

    private let imageHeight: CGFloat = 260

    private var quantityInCart: Int {
        cart.items.first(where: { $0.product.id == product.id })?.quantity ?? 0
    }

    var body: some View {
        NavigationLink {
            ProductDetailsView(product: product)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                imageSection
                contentSection
                    .padding(18)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.black.opacity(0.03), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 14, x: 0, y: 6)
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var imageSection: some View {
        ZStack(alignment: .topTrailing) {
            productImageContainer

            if product.isFeatured {
                Text("TOP")
                    .font(AppFont.medium(11))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.red)
                    .clipShape(Capsule())
                    .padding(12)
            }
        }
        .frame(height: imageHeight)
        .frame(maxWidth: .infinity)
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 28,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 28
            )
        )
        .clipped()
    }

    private var productImageContainer: some View {
        GeometryReader { geo in
            ZStack {
                Color(.systemGray6)

                if let imageURL = product.imageURL,
                   let url = URL(string: imageURL),
                   !imageURL.isEmpty {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            ZStack {
                                Color(.systemGray6)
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
            .clipped()
        }
        .frame(height: imageHeight)
    }

    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                Text(priceTextNoDecimals(product.price))
                    .font(AppFont.bold(20))
                    .foregroundStyle(.black)

                Spacer()

                quantityControl
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(product.title)
                    .font(AppFont.semibold(17))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)

                if product.weightGrams != nil || product.piecesCount != nil {
                    HStack(spacing: 10) {
                        if let grams = product.weightGrams {
                            HStack(spacing: 5) {
                                Image(systemName: "scalemass")
                                    .font(.system(size: 11, weight: .medium))

                                Text("\(grams) g")
                                    .font(AppFont.regular(11))
                            }
                            .foregroundStyle(.secondary)
                        }

                        if let pieces = product.piecesCount {
                            Text("\(pieces) szt.")
                                .font(AppFont.regular(11))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if let shortDescription = product.shortDescription,
                   !shortDescription.isEmpty {
                    Text(shortDescription)
                        .font(AppFont.regular(12))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                }
            }

            Text("Zobacz więcej →")
                .font(AppFont.medium(13))
                .foregroundStyle(Color.red)
        }
    }

    private func placeholderImage(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Color(.systemGray6)

            Image(systemName: "photo")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)
        }
        .frame(width: width, height: height)
        .clipped()
    }

    private var quantityControl: some View {
        HStack(spacing: 14) {
            Button {
                if quantityInCart > 0 {
                    cart.removeOne(product)
                }
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(Color(.systemGray5))
                    .foregroundStyle(.black)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            Text("\(quantityInCart)")
                .font(AppFont.semibold(18))
                .foregroundStyle(.black)
                .frame(minWidth: 20)

            Button {
                cart.add(product)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(Color.red)
                    .foregroundStyle(.white)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .onTapGesture { }
    }

    private func priceTextNoDecimals(_ value: Double) -> String {
        "\(Int(value))zł"
    }
}
