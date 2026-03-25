import SwiftUI

struct SplashView: View {
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.99

    var body: some View {
        ZStack {
            Color(red: 0.949, green: 0.949, blue: 0.949)
                .ignoresSafeArea()

            VStack {
                Spacer()

                VStack(spacing: 4) {
                    Image("senpay_logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 140, height: 140)
                        .padding(.bottom, 8)

                    Text("SENPAY SUSHI")
                        .font(.custom("Unbounded-Bold", size: 26))
                        .foregroundStyle(.black)

                    Text("ZAKOCHAJ SIĘ W SMAKU")
                        .font(.custom("Unbounded-Regular", size: 11.5))
                        .tracking(0.2)
                        .foregroundStyle(.black)
                }

                Spacer()
            }
            .offset(y: -95)
            .padding(.horizontal, 24)
            .opacity(opacity)
            .scaleEffect(scale)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                opacity = 1
                scale = 1
            }
        }
    }
}
