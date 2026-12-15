import SwiftUI

@main
struct TyGiaVietNamApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.locale, Locale(identifier: "vi_VN"))
        }
    }
}
