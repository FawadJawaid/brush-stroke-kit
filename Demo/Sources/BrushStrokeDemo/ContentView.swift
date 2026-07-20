import SwiftUI

struct ContentView: View {
    @State private var clearTrigger = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("BrushStrokeKit demo")
                    .font(.headline)
                Spacer()
                Button("Clear") { clearTrigger = true }
            }
            .padding()
            Text("Draw with your finger or Apple Pencil. Width responds to pressure and speed.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
                .padding(.bottom, 8)
            StrokeCanvasRepresentable(clearTrigger: $clearTrigger)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

#Preview {
    ContentView()
}
