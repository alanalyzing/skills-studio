import Foundation
import SwiftUI

@MainActor
class SessionsViewModel: ObservableObject {
    @Published var sessions: [RecordingSession] = []
    @Published var selectedSession: RecordingSession?

    func addSession(_ session: RecordingSession) {
        sessions.insert(session, at: 0)
    }

    func removeSession(_ session: RecordingSession) {
        sessions.removeAll { $0.id == session.id }
        if selectedSession?.id == session.id {
            selectedSession = nil
        }
    }
}
