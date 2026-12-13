import Testing
@testable import ToDoCore

struct AppearanceTests {
    @Test func defaultsToDayWhenNothingSaved() {
        #expect(AppearanceMode(saved: nil) == .light)
        #expect(AppearanceMode(saved: "nonsense") == .light)
    }

    @Test func restoresTheSavedChoice() {
        for mode in AppearanceMode.allCases {
            #expect(AppearanceMode(saved: mode.rawValue) == mode)
        }
    }

    @Test func titlesInAllThreeLanguages() {
        #expect(AppearanceMode.light.title(.uz) == "Kun")
        #expect(AppearanceMode.dark.title(.uz) == "Tun")
        #expect(AppearanceMode.system.title(.uz) == "Avtomatik")
        #expect(AppearanceMode.dark.title(.ru) == "Ночь")
        #expect(AppearanceMode.dark.title(.en) == "Night")
        #expect(AppearanceMode.system.title(.en) == "Automatic")
    }
}
