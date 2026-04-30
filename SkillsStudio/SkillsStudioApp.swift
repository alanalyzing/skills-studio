



import SwiftUI

@main
struct SkillsStudioApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var sessionsVM = SessionsViewModel()
    @StateObject private var skillsVM = SkillsViewModel()
    @State private var recordingVM: RecordingViewModel?

    var body: some Scene {
        WindowGroup {
            Group {
                if let vm = recordingVM {
                    ContentView()
                        .environmentObject(settings)
                        .environmentObject(vm)
                        .environmentObject(sessionsVM)
                        .environmentObject(skillsVM)
                } else {
                    ProgressView("Loading...")
                        .onAppear {
                            recordingVM = RecordingViewModel(settings: settings)
                        }
                }
            }
            .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1100, height: 750)
    }
}
