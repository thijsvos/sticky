import SwiftUI

struct ContentView: View {
    @ObservedObject var noteStore = AppDelegate.noteStore
    @State private var searchText = ""
    @FocusState private var isSearchFieldFocused: Bool
    @State private var copiedNoteId: UUID?
    @State private var hoveredDeleteId: UUID?
    @State private var hoveredCopyId: UUID?

    var filteredNotes: [Note] {
        if searchText.isEmpty {
            return noteStore.notes
        } else {
            return noteStore.notes.filter { $0.content.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Sticky Notes")
                .font(.title2)
                .padding(.top)
                .padding(.bottom, 8)

            // Search Bar
            HStack {
                TextField("Search...", text: $searchText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .focused($isSearchFieldFocused)
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                        isSearchFieldFocused = false
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 8)

            Divider()

            if filteredNotes.isEmpty {
                VStack {
                    Spacer()
                    if noteStore.notes.isEmpty {
                        Text("No notes yet!")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Select text anywhere and press SHIFT three times to save a note.")
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                    } else {
                        Text("No notes match your search.")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
            } else {
                ScrollViewReader { proxy in
                    List {
                        ForEach(filteredNotes) { note in
                            VStack(alignment: .leading, spacing: 5) {
                                Text(note.content)
                                    .textSelection(.enabled)
                                
                                HStack {
                                    Spacer()
                                    
                                    Button(action: {
                                        noteStore.deleteNote(note: note)
                                    }) {
                                        Image(systemName: hoveredDeleteId == note.id ? "trash.fill" : "trash")
                                            .foregroundColor(.red)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .onHover { isHovering in
                                        self.hoveredDeleteId = isHovering ? note.id : nil
                                    }
                                    
                                    Button(action: {
                                        copyToClipboard(text: note.content)
                                        copiedNoteId = note.id
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                            if copiedNoteId == note.id {
                                                copiedNoteId = nil
                                            }
                                        }
                                    }) {
                                        Image(systemName: copiedNoteId == note.id ? "checkmark" : (hoveredCopyId == note.id ? "doc.on.doc.fill" : "doc.on.doc"))
                                            .frame(width: 16, height: 16)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .onHover { isHovering in
                                        self.hoveredCopyId = isHovering ? note.id : nil
                                    }
                                    
                                    Text(note.timestamp.formatted(date: .numeric, time: .shortened))
                                }
                                .font(.caption)
                                .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.inset)
                    .onAppear {
                        scrollToTop(proxy: proxy)
                    }
                    .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
                        scrollToTop(proxy: proxy)
                    }
                }
            }
            
            Divider()
            
            HStack {
                Button("Clear All", action: clearAllNotes)
                    .foregroundColor(.red)
                Spacer()
                Button("Quit", action: { NSApplication.shared.terminate(nil) })
            }
            .padding()
        }
        .frame(width: 350, height: 500)
        .background(
            Button(action: {
                isSearchFieldFocused = true
            }) {
                EmptyView()
            }
            .keyboardShortcut("f", modifiers: .command)
            .hidden()
        )
    }
    
    private func scrollToTop(proxy: ScrollViewProxy) {
        if let firstNoteId = filteredNotes.first?.id {
            proxy.scrollTo(firstNoteId, anchor: .top)
        }
    }
    
    private func clearAllNotes() {
        noteStore.notes.removeAll()
        noteStore.save()
    }

    private func copyToClipboard(text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        let previewStore = NoteStore()
        previewStore.notes = [
            Note(id: UUID(), content: "This is a sample note from the preview.", timestamp: Date()),
            Note(id: UUID(), content: "You can select text in this note.", timestamp: Date().addingTimeInterval(-600)),
            Note(id: UUID(), content: "And another one from yesterday.", timestamp: Date().addingTimeInterval(-86400))
        ]
        return ContentView(noteStore: previewStore)
    }
}