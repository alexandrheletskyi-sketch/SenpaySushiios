import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    loadingView
                } else if let errorMessage = viewModel.errorMessage {
                    errorView(message: errorMessage)
                } else {
                    contentView
                }
            }
            .background(Color(.systemGray6))
            .toolbar(.hidden, for: .navigationBar)
            .task {
                if viewModel.categories.isEmpty && viewModel.products.isEmpty {
                    await viewModel.load()
                }
            }
        }
    }

    private var loadingView: some View {
        VStack {
            Spacer()
            ProgressView()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGray6))
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 12) {
            Text("Failed to load menu")
                .font(AppFont.semibold(20))

            Text(message)
                .font(AppFont.regular(13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task {
                    await viewModel.load()
                }
            } label: {
                Text("Try Again")
                    .font(AppFont.semibold(16))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color.red)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGray6))
    }

    private var contentView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                topMessageBar
                header
                categoryChips
                promoBanner
                sectionTitle
                productsSection
            }
            .padding(.bottom, 24)
        }
        .background(Color(.systemGray6))
    }

    private var topMessageBar: some View {
        Text("❤️ Spróbuj i zakochaj się w smaku")
            .font(AppFont.medium(14))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.red)
    }

    private var header: some View {
        HStack {
            Image("senpay_logo")
                .resizable()
                .scaledToFit()
                .frame(height: 82)

            Spacer()
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                categoryButton(
                    title: "Wszystko",
                    isSelected: viewModel.selectedCategoryID == nil
                ) {
                    viewModel.selectAll()
                }

                ForEach(viewModel.categories) { category in
                    categoryButton(
                        title: category.name,
                        isSelected: viewModel.selectedCategoryID == category.id
                    ) {
                        viewModel.selectCategory(category.id)
                    }
                }
            }
            .padding(.horizontal, 22)
        }
    }

    private var promoBanner: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.black.opacity(0.08))
                .frame(height: 180)
                .overlay {
                    bannerImage
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .allowsHitTesting(false)
                }
                .clipShape(RoundedRectangle(cornerRadius: 28))

            LinearGradient(
                colors: [
                    Color.black.opacity(0.58),
                    Color.black.opacity(0.18),
                    .clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(height: 180)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 6) {
                Text("Smak, który zostaje")
                    .font(AppFont.semibold(18))
                    .foregroundStyle(.white)

                Text("Zapraszamy na świeże rolki pełne smaku ❤️")
                    .font(AppFont.regular(13))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
            .padding(22)
            .allowsHitTesting(false)
        }
        .padding(.horizontal, 22)
    }

    private var bannerImage: some View {
        GeometryReader { geo in
            Group {
                if let featured = viewModel.filteredProducts.first(where: {
                    $0.imageURL != nil && !($0.imageURL?.isEmpty ?? true)
                }),
                   let imageURL = featured.imageURL,
                   let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .empty:
                            Rectangle()
                                .fill(Color(.systemGray5))

                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()

                        case .failure:
                            placeholderBanner

                        @unknown default:
                            placeholderBanner
                        }
                    }
                } else {
                    placeholderBanner
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .frame(height: 180)
    }

    private var placeholderBanner: some View {
        Rectangle()
            .fill(Color(.systemGray5))
            .overlay {
                Image(systemName: "photo")
                    .font(.system(size: 30))
                    .foregroundStyle(.secondary)
            }
    }

    private var sectionTitle: some View {
        Text(sectionName)
            .font(AppFont.bold(26))
            .foregroundStyle(.black)
            .padding(.horizontal, 22)
    }

    private var sectionName: String {
        guard let selectedCategoryID = viewModel.selectedCategoryID,
              let category = viewModel.categories.first(where: { $0.id == selectedCategoryID }) else {
            return "Wszystko"
        }
        return category.name
    }

    private var productsSection: some View {
        LazyVStack(spacing: 22) {
            ForEach(viewModel.filteredProducts) { product in
                ProductCardView(product: product)
            }
        }
        .padding(.horizontal, 22)
    }

    private func categoryButton(
        title: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.medium(13))
                .foregroundStyle(isSelected ? .white : .black)
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(isSelected ? Color.red : Color.white)
                .clipShape(Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
