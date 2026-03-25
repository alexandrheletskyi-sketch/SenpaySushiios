import SwiftUI

struct AdminProductsView: View {
    @State private var viewModel = AdminProductsViewModel()
    @State private var showCreateProduct = false
    @State private var selectedRewardProduct: AdminProductRow?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color(.systemGray6)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    Group {
                        if viewModel.isLoading && viewModel.products.isEmpty {
                            loadingState
                        } else if let errorMessage = viewModel.errorMessage, viewModel.products.isEmpty {
                            errorState(message: errorMessage)
                        } else if viewModel.products.isEmpty {
                            emptyState
                        } else {
                            productsContent
                        }
                    }
                }
            }
            .sheet(isPresented: $showCreateProduct) {
                CreateProductView {
                    await viewModel.load()
                }
            }
            .sheet(item: $selectedRewardProduct) { product in
                RewardProductSheet(product: product) {
                    await viewModel.load()
                }
            }
            .task {
                if viewModel.products.isEmpty {
                    await viewModel.load()
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Admin")
                .font(.custom("Unbounded", size: 28))
                .fontWeight(.bold)
                .foregroundStyle(.black)

            Spacer()

            NavigationLink {
                AdminSlotsView()
            } label: {
                Image(systemName: "calendar")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(Color.black)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 8)
            }
            .buttonStyle(.plain)

            Button {
                showCreateProduct = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(Color.red)
                    .clipShape(Circle())
                    .shadow(color: .red.opacity(0.2), radius: 12, x: 0, y: 8)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 16)
    }

    private var loadingState: some View {
        VStack(spacing: 18) {
            ProgressView()

            Text("Ładowanie produktów")
                .font(.custom("Unbounded", size: 13))
                .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.12))
                    .frame(width: 88, height: 88)

                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(.red)
            }

            VStack(spacing: 8) {
                Text("Nie udało się wczytać produktów")
                    .font(.custom("Unbounded", size: 16))
                    .fontWeight(.medium)
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.custom("Unbounded", size: 11))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Button {
                Task {
                    await viewModel.load()
                }
            } label: {
                Text("Spróbuj ponownie")
                    .font(.custom("Unbounded", size: 13))
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 14)
                    .background(Color.red)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(Color.red)
                    .frame(width: 96, height: 96)
                    .shadow(color: .red.opacity(0.2), radius: 14, x: 0, y: 8)

                Image(systemName: "shippingbox")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.white)
            }

            VStack(spacing: 8) {
                Text("Brak produktów")
                    .font(.custom("Unbounded", size: 18))
                    .fontWeight(.medium)
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)

                Text("Dodaj pierwszy produkt, aby zacząć zarządzać menu")
                    .font(.custom("Unbounded", size: 11))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }

    private var productsContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                ForEach(viewModel.products) { product in
                    productCard(product)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .refreshable {
            await viewModel.load()
        }
    }

    private func productCard(_ product: AdminProductRow) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                productThumbnail(product)

                VStack(alignment: .leading, spacing: 8) {
                    Text(product.title)
                        .font(.custom("Unbounded", size: 14))
                        .fontWeight(.medium)
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)

                    Text(priceText(product.price))
                        .font(.custom("Unbounded", size: 11))
                        .foregroundStyle(.gray)

                    if let categoryName = product.category?.name {
                        Text(categoryName)
                            .font(.custom("Unbounded", size: 10))
                            .foregroundStyle(.gray)
                            .lineLimit(1)
                    }

                    if product.rewardIsActive, let rewardPoints = product.rewardPoints {
                        Text("\(rewardPoints) pkt")
                            .font(.custom("Unbounded", size: 10))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                Spacer()
            }

            HStack(spacing: 10) {
                statusChip(
                    text: product.isActive ? "Aktywny" : "Ukryty",
                    isPositive: product.isActive
                )

                statusChip(
                    text: product.inStock ? "Dostępny" : "Brak",
                    isPositive: product.inStock
                )

                statusChip(
                    text: product.rewardIsActive ? "Nagroda" : "Bez nagrody",
                    isPositive: product.rewardIsActive
                )

                Spacer()
            }

            Button {
                selectedRewardProduct = product
            } label: {
                Text(product.rewardIsActive ? "Edytuj nagrodę" : "Dodaj do katalogu nagród")
                    .font(.custom("Unbounded", size: 11))
                    .fontWeight(.medium)
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.orange.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 6)
    }

    private func productThumbnail(_ product: AdminProductRow) -> some View {
        Group {
            if let imageURL = product.imageURL, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        thumbnailPlaceholder
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        thumbnailPlaceholder
                    @unknown default:
                        thumbnailPlaceholder
                    }
                }
            } else {
                thumbnailPlaceholder
            }
        }
        .frame(width: 76, height: 76)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var thumbnailPlaceholder: some View {
        RoundedRectangle(cornerRadius: 18)
            .fill(Color(.systemGray5))
            .overlay {
                Image(systemName: "photo")
                    .font(.system(size: 20))
                    .foregroundStyle(.secondary)
            }
    }

    private func statusChip(text: String, isPositive: Bool) -> some View {
        Text(text)
            .font(.custom("Unbounded", size: 9))
            .foregroundStyle(isPositive ? Color.green : Color.red)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                isPositive ? Color.green.opacity(0.12) : Color.red.opacity(0.12)
            )
            .clipShape(Capsule())
    }

    private func priceText(_ value: Double) -> String {
        String(format: "%.2f zł", value)
    }
}
