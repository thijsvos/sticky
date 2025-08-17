import Foundation

struct Note: Codable, Identifiable, Hashable {
    let id: UUID
    let content: String
    let timestamp: Date
}

class NoteStore: ObservableObject {
    @Published var notes: [Note] = []
    private static func fileURL() throws -> URL {
        guard let supportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            // Fallback for rare cases where Application Support is not available
            return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("notes.json")
        }
        
        // Use the app's bundle identifier to create a unique folder
        let appSupportDir = supportDir.appendingPathComponent(Bundle.main.bundleIdentifier ?? "com.example.sticky")
        
        // Create the directory if it doesn't exist
        if !FileManager.default.fileExists(atPath: appSupportDir.path) {
            try FileManager.default.createDirectory(at: appSupportDir, withIntermediateDirectories: true, attributes: nil)
        }
        
        return appSupportDir.appendingPathComponent("notes.json")
    }

    func load() {
        do {
            let fileURL = try Self.fileURL()
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            // Sort by newest first, so newest appears at the top
            notes = try decoder.decode([Note].self, from: data).sorted(by: { $0.timestamp > $1.timestamp })
        } catch {
            print("Could not load notes, starting fresh. Error: \(error)")
            self.notes = []
        }
    }

    func save() {
        do {
            let fileURL = try Self.fileURL()
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(notes)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Could not save notes: \(error)")
        }
    }

    func addNote(content: String) {
        let newNote = Note(id: UUID(), content: content, timestamp: Date())
        // Add new notes to the beginning of the array
        notes.insert(newNote, at: 0)
        save()
    }

    func deleteNote(note: Note) {
        notes.removeAll { $0.id == note.id }
        save()
    }
}
