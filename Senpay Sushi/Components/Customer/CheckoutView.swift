import SwiftUI

struct CheckoutView: View {
    @Environment(CartManager.self) private var cart
    @Environment(AuthManager.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = CheckoutViewModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(.systemGray6)
                .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 14) {
                    headerSection
                    heroTitleSection
                    pickupBadgeSection
                    pickupTimeSection
                    contactSection
                    chopsticksSection
                    paymentSection
                    infoSection
                    termsSection
                    summarySection
                    statusSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 150)
            }

            submitButtonBar
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            viewModel.fulfillmentType = .pickup

            if viewModel.customerEmail.isEmpty {
                viewModel.customerEmail = auth.profile?.email ?? ""
            }

            await viewModel.loadSlots()
        }
    }

    private var nearestAvailableTitle: String {
        "Najbliższy możliwy odbiór"
    }

    private var nearestAvailableSubtitle: String {
        if let firstAvailable = viewModel.availableSlots.first(where: { $0.isAvailable })?.time {
            return "Najbliższy możliwy odbiór (\(firstAvailable))"
        }
        return "Brak wolnych terminów"
    }

    private var acceptTermsText: AttributedString {
        var text = AttributedString("Akceptuję regulamin i politykę prywatności")

        if let regulaminRange = text.range(of: "regulamin") {
            text[regulaminRange].link = URL(string: "https://senpaysushi.pl/Terms")
            text[regulaminRange].foregroundColor = .red
            text[regulaminRange].underlineStyle = .single
        }

        if let privacyRange = text.range(of: "politykę prywatności") {
            text[privacyRange].link = URL(string: "https://senpaysushi.pl/PrivacyPolicy")
            text[privacyRange].foregroundColor = .red
            text[privacyRange].underlineStyle = .single
        }

        return text
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(width: 44, height: 44)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            Image(systemName: "person")
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(.gray)
                .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 4)
    }

    private var heroTitleSection: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 0)
                .fill(Color(.systemGray6))

            Text("Twoje\nzamówienie")
                .multilineTextAlignment(.center)
                .font(.custom("Unbounded", size: 28))
                .fontWeight(.bold)
                .foregroundStyle(.black)
                .padding(.vertical, 28)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Sections

    private var pickupBadgeSection: some View {
        cardSection(title: "Odbiór osobisty") {
            optionTile(
                icon: "location.fill",
                iconBackground: .red,
                title: "Odbiór osobisty",
                subtitle: "Odbierz zamówienie w restauracji",
                isSelected: true
            )
        }
    }

    private var pickupTimeSection: some View {
        cardSection(
            title: "Godzina odbioru *",
            subtitle: "Kiedy chcesz odebrać zamówienie?"
        ) {
            VStack(spacing: 14) {
                pickupOptionCard(.asSoonAsPossible)
                pickupOptionCard(.specificTime)

                if viewModel.pickupOption == .specificTime {
                    Divider()
                        .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Wybierz godzinę odbioru:")
                            .font(.custom("Unbounded", size: 14))
                            .foregroundStyle(.gray)

                        if viewModel.isLoadingSlots {
                            HStack(spacing: 10) {
                                ProgressView()

                                Text("Ładowanie dostępnych godzin...")
                                    .font(.custom("Unbounded", size: 12))
                                    .foregroundStyle(.gray)
                            }
                            .padding(.vertical, 8)
                        } else if viewModel.availableSlots.isEmpty {
                            Text("Brak dostępnych godzin")
                                .font(.custom("Unbounded", size: 12))
                                .foregroundStyle(.gray)
                        } else {
                            LazyVGrid(columns: [
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)
                            ], spacing: 10) {
                                ForEach(viewModel.availableSlots) { slot in
                                    Button {
                                        viewModel.selectSpecificSlot(slot.time)
                                    } label: {
                                        VStack(spacing: 4) {
                                            Text(slot.time)
                                                .font(.custom("Unbounded", size: 13))
                                                .fontWeight(.medium)
                                                .foregroundStyle(
                                                    !slot.isAvailable ? .gray :
                                                    viewModel.selectedPickupTime == slot.time ? .white : .black
                                                )

                                            if slot.isAvailable {
                                                Text("\(slot.currentOrders)/\(slot.maxOrders)")
                                                    .font(.custom("Unbounded", size: 10))
                                                    .foregroundStyle(
                                                        viewModel.selectedPickupTime == slot.time ? .white.opacity(0.9) : .gray
                                                    )
                                            } else {
                                                Text("Pełny")
                                                    .font(.custom("Unbounded", size: 10))
                                                    .foregroundStyle(.gray)
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 56)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(
                                                    !slot.isAvailable ? Color(.systemGray5) :
                                                    viewModel.selectedPickupTime == slot.time ? Color.red : Color.white
                                                )
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(
                                                    !slot.isAvailable ? Color(.systemGray4) :
                                                    viewModel.selectedPickupTime == slot.time ? Color.red : Color(.systemGray4),
                                                    lineWidth: 1
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(!slot.isAvailable)
                                }
                            }
                        }
                    }
                }

                Text("Godzina odbioru jest przewidywana i może ulec niewielkiej zmianie")
                    .font(.custom("Unbounded", size: 12))
                    .foregroundStyle(.gray)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 2)
            }
        }
    }

    private var contactSection: some View {
        cardSection(title: "Dane kontaktowe") {
            VStack(spacing: 14) {
                iconTextField(
                    systemName: "person",
                    placeholder: "Imię *",
                    text: $viewModel.customerName
                )

                phoneField

                iconTextField(
                    systemName: "envelope",
                    placeholder: "Adres e-mail (opcjonalnie)",
                    text: $viewModel.customerEmail,
                    keyboardType: .emailAddress
                )

                commentField
            }
        }
    }

    private var chopsticksSection: some View {
        cardSection(
            title: "Pałeczki do sushi",
            subtitle: "Wskaż liczbę porcji dla tego zamówienia"
        ) {
            HStack {
                Text("Liczba porcji:")
                    .font(.custom("Unbounded", size: 14))
                    .fontWeight(.medium)
                    .foregroundStyle(.black)

                Spacer()

                HStack(spacing: 22) {
                    stepButton(symbol: "minus") {
                        if viewModel.chopsticksCount > 0 {
                            viewModel.chopsticksCount -= 1
                        }
                    }

                    Text("\(viewModel.chopsticksCount)")
                        .font(.custom("Unbounded", size: 20))
                        .fontWeight(.bold)
                        .frame(minWidth: 24)

                    stepButton(symbol: "plus") {
                        viewModel.chopsticksCount += 1
                    }
                }
            }
        }
    }

    private var paymentSection: some View {
        cardSection(title: "Sposób płatności") {
            optionTile(
                icon: "wallet.pass.fill",
                iconBackground: .red,
                title: "Gotówka lub karta przy odbiorze",
                subtitle: "Zapłać przy odbiorze zamówienia",
                isSelected: true
            )
        }
    }

    private var infoSection: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Color.blue.opacity(0.07))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.blue.opacity(0.22), lineWidth: 1)
            )
            .overlay {
                Text("Zamówienia można składać o dowolnej porze, realizacja startuje od godziny 12:00. Ostatnie zamówienia przyjmujemy 30 minut przed zamknięciem lokalu.")
                    .font(.custom("Unbounded", size: 12))
                    .foregroundStyle(Color.blue)
                    .multilineTextAlignment(.center)
                    .padding(22)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 120)
    }

    private var termsSection: some View {
        Button {
            viewModel.acceptedTerms.toggle()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.black.opacity(0.65), lineWidth: 1.5)
                        .frame(width: 24, height: 24)

                    if viewModel.acceptedTerms {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.black)
                    }
                }

                Text(acceptTermsText)
                    .font(.custom("Unbounded", size: 14))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.leading)
                    .tint(.red)

                Spacer()
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var summarySection: some View {
        cardSection(title: "Podsumowanie") {
            if cart.items.isEmpty {
                Text("Koszyk jest pusty")
                    .font(.custom("Unbounded", size: 12))
                    .foregroundStyle(.gray)
            } else {
                VStack(spacing: 16) {
                    ForEach(cart.items) { item in
                        HStack(alignment: .top, spacing: 12) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(.systemGray5))
                                .frame(width: 72, height: 72)
                                .overlay {
                                    if let imageURL = URL(string: item.product.imageURL ?? "") {
                                        AsyncImage(url: imageURL) { image in
                                            image
                                                .resizable()
                                                .scaledToFill()
                                        } placeholder: {
                                            Color(.systemGray5)
                                        }
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    } else {
                                        Image(systemName: "photo")
                                            .foregroundStyle(.gray)
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                            VStack(alignment: .leading, spacing: 10) {
                                Text(item.product.title)
                                    .font(.custom("Unbounded", size: 14))
                                    .fontWeight(.medium)
                                    .multilineTextAlignment(.leading)
                                    .foregroundStyle(.black)

                                HStack(spacing: 16) {
                                    quantityButton(symbol: "minus")
                                    Text("\(item.quantity)")
                                        .font(.custom("Unbounded", size: 16))
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.black)
                                    quantityButton(symbol: "plus", filled: true)
                                }
                            }

                            Spacer()

                            Text(priceText(item.totalPrice))
                                .font(.custom("Unbounded", size: 16))
                                .fontWeight(.bold)
                                .foregroundStyle(.black)
                        }

                        Divider()

                        if item.id == cart.items.last?.id {
                            HStack {
                                Text("Suma częściowa")
                                    .font(.custom("Unbounded", size: 13))
                                    .foregroundStyle(.gray)

                                Spacer()

                                Text(priceText(cart.totalAmount))
                                    .font(.custom("Unbounded", size: 14))
                                    .fontWeight(.medium)
                                    .foregroundStyle(.black)
                            }

                            HStack {
                                Text("Razem")
                                    .font(.custom("Unbounded", size: 17))
                                    .fontWeight(.bold)
                                    .foregroundStyle(.black)

                                Spacer()

                                Text(priceText(cart.totalAmount))
                                    .font(.custom("Unbounded", size: 18))
                                    .fontWeight(.bold)
                                    .foregroundStyle(.black)
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statusSection: some View {
        if let errorMessage = viewModel.errorMessage {
            Text(errorMessage)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
        }

        if let successMessage = viewModel.successMessage {
            Text(successMessage)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.green)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
        }
    }

    // MARK: - Bottom button

    private var submitButtonBar: some View {
        Button {
            Task {
                await viewModel.submitOrder(cart: cart, auth: auth)
                if cart.items.isEmpty {
                    dismiss()
                }
            }
        } label: {
            HStack {
                if viewModel.isSubmitting {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Złóż zamówienie • \(priceText(cart.totalAmount))")
                        .font(.custom("Unbounded", size: 16))
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(cart.items.isEmpty ? Color.gray : Color.red)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isSubmitting || cart.items.isEmpty)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .padding(.horizontal, 4)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    // MARK: - Components

    private func cardSection<Content: View>(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.custom("Unbounded", size: 18))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)

                if let subtitle {
                    Text(subtitle)
                        .font(.custom("Unbounded", size: 12))
                        .foregroundStyle(.gray)
                }
            }

            content()
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func pickupOptionCard(_ option: PickupOption) -> some View {
        Button {
            switch option {
            case .asSoonAsPossible:
                viewModel.pickupOption = .asSoonAsPossible
                viewModel.selectedPickupTime = viewModel.availableSlots.first(where: { $0.isAvailable })?.time

            case .specificTime:
                viewModel.pickupOption = .specificTime
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(viewModel.pickupOption == option ? Color.red : Color(.systemGray4), lineWidth: 2)
                        .frame(width: 28, height: 28)

                    if viewModel.pickupOption == option {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 12, height: 12)
                    }
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(option == .asSoonAsPossible ? nearestAvailableTitle : "Wybierz godzinę")
                        .font(.custom("Unbounded", size: 15))
                        .fontWeight(.semibold)
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.leading)

                    Text(option == .asSoonAsPossible ? nearestAvailableSubtitle : "Zamówię na konkretną godzinę")
                        .font(.custom("Unbounded", size: 12))
                        .foregroundStyle(.gray)
                        .multilineTextAlignment(.leading)
                }

                Spacer()
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(viewModel.pickupOption == option ? Color.red.opacity(0.04) : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(viewModel.pickupOption == option ? Color.red : Color(.systemGray4), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func optionTile(
        icon: String,
        iconBackground: Color,
        title: String,
        subtitle: String,
        isSelected: Bool
    ) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(iconBackground)
                    .frame(width: 46, height: 46)

                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.custom("Unbounded", size: 15))
                    .fontWeight(.semibold)
                    .foregroundStyle(.black)

                Text(subtitle)
                    .font(.custom("Unbounded", size: 12))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.leading)
            }

            Spacer()
        }
        .padding(16)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(isSelected ? Color.red : Color.clear, lineWidth: 1.5)
        )
    }

    private func iconTextField(
        systemName: String,
        placeholder: String,
        text: Binding<String>,
        keyboardType: UIKeyboardType = .default
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemName)
                .font(.system(size: 20))
                .foregroundStyle(.gray)
                .frame(width: 24)

            TextField("", text: text, prompt: Text(placeholder).foregroundColor(.gray))
                .font(.custom("Unbounded", size: 14))
                .keyboardType(keyboardType)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(.black)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(Color.white)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var phoneField: some View {
        HStack(spacing: 12) {
            Image(systemName: "phone")
                .font(.system(size: 20))
                .foregroundStyle(.gray)
                .frame(width: 24)

            Text("+48")
                .font(.custom("Unbounded", size: 14))
                .foregroundStyle(.black)

            Rectangle()
                .fill(Color(.systemGray4))
                .frame(width: 1, height: 24)

            TextField("", text: $viewModel.customerPhone, prompt: Text("Telefon *").foregroundColor(.gray))
                .font(.custom("Unbounded", size: 14))
                .keyboardType(.phonePad)
                .foregroundStyle(.black)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(Color.white)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var commentField: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "bubble.left")
                .font(.system(size: 20))
                .foregroundStyle(.gray)
                .frame(width: 24)
                .padding(.top, 16)

            ZStack(alignment: .topLeading) {
                if viewModel.comment.isEmpty {
                    Text("Komentarz do zamówienia\n(opcjonalnie)")
                        .font(.custom("Unbounded", size: 14))
                        .foregroundStyle(.gray)
                        .padding(.top, 14)
                        .padding(.leading, 2)
                }

                TextEditor(text: $viewModel.comment)
                    .font(.custom("Unbounded", size: 14))
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 100)
                    .padding(.top, 6)
                    .foregroundStyle(.black)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.white)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func stepButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 42, height: 42)
                .background(Color(.systemGray6))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private func quantityButton(symbol: String, filled: Bool = false) -> some View {
        Circle()
            .fill(filled ? Color.red : Color(.systemGray6))
            .frame(width: 34, height: 34)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(filled ? .white : .black)
            }
    }

    private func priceText(_ value: Double) -> String {
        let cleaned = value.rounded(.towardZero) == value
            ? String(format: "%.0f", value)
            : String(format: "%.2f", value)

        return "\(cleaned) zł"
    }
}
