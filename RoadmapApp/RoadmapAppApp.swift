import SwiftUI

// MARK: - T-Shirt Size

enum TShirtSize: String, CaseIterable, Identifiable, Codable {
    case xs, `s`, m, l, xl, xxl

    var id: String { rawValue }

    var storyPoints: Int {
        switch self {
        case .xs: return 1
        case .s: return 2
        case .m: return 3
        case .l: return 5
        case .xl: return 8
        case .xxl: return 13
        }
    }

    var displayName: String {
        rawValue.uppercased()
    }

    var systemImage: String {
        switch self {
        case .xs: return "1.circle.fill"
        case .s: return "2.circle.fill"
        case .m: return "3.circle.fill"
        case .l: return "5.circle.fill"
        case .xl: return "8.circle.fill"
        case .xxl: return "13.circle.fill"
        }
    }

    var colorHex: String {
        switch self {
        case .xs: return "#A0C39E"
        case .s: return "#78B052"
        case .m: return "#4A9826"
        case .l: return "#2E8B57"
        case .xl: return "#906D42"
        case .xxl: return "#C8553D"
        }
    }
}

// MARK: - Models

struct RoadmapTask: Identifiable {
    var id: UUID = UUID()
    var title: String
    var description: String = ""
    var tShirtSize: TShirtSize?
    var isComplete: Bool = false

    init(title: String = "New Task", description: String = "", tShirtSize: TShirtSize? = nil, isComplete: Bool = false) {
        self.title = title
        self.description = description
        self.tShirtSize = tShirtSize
        self.isComplete = isComplete
    }
}

struct Story: Identifiable {
    var id: UUID = UUID()
    var title: String
    var description: String = ""
    var tShirtSize: TShirtSize?
    var isExpanded: Bool = true
    var tasks: [RoadmapTask] = []

    var rolledUpStoryPoints: Int {
        tasks.reduce(0) { $0 + ($1.tShirtSize?.storyPoints ?? 0) }
    }

    var isPointsLocked: Bool {
        tasks.contains { $0.tShirtSize != nil }
    }

    var pointsDisplay: String {
        if isPointsLocked {
            return rolledUpStoryPoints > 0 ? "\(rolledUpStoryPoints)" : "-"
        } else {
            if let size = tShirtSize {
                return "\(size.displayName) \(size.storyPoints)"
            }
            return "-"
        }
    }

    var progress: Double {
        guard !tasks.isEmpty else { return 0 }
        return Double(tasks.filter { $0.isComplete }.count) / Double(tasks.count)
    }

    var progressPercent: Int {
        Int(progress * 100)
    }

    init(title: String = "New Story", description: String = "") {
        self.title = title
        self.description = description
    }
}

struct Epic: Identifiable {
    var id: UUID = UUID()
    var title: String
    var description: String = ""
    var tShirtSize: TShirtSize?
    var isExpanded: Bool = true
    var stories: [Story] = []

    var color: String {
        let colors = ["#FF6B6B", "#4ECDC4", "#45B7D1", "#96CEB4", "#FFEAA7", "#DDA0DD", "#98D8C8", "#F7DC6F"]
        let hash = id.uuidString.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return colors[hash % colors.count]
    }

    var rolledUpStoryPoints: Int {
        stories.reduce(0) { $0 + $1.rolledUpStoryPoints }
    }

    var isPointsLocked: Bool {
        stories.contains { $0.tShirtSize != nil || $0.rolledUpStoryPoints > 0 }
    }

    var pointsDisplay: String {
        if isPointsLocked {
            return rolledUpStoryPoints > 0 ? "\(rolledUpStoryPoints)" : "-"
        } else {
            if let size = tShirtSize {
                return "\(size.displayName) \(size.storyPoints)"
            }
            return "-"
        }
    }

    var progress: Double {
        var total = 0
        var completed = 0
        for story in stories {
            for task in story.tasks {
                total += 1
                if task.isComplete { completed += 1 }
            }
        }
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }

    var progressPercent: Int {
        Int(progress * 100)
    }

    init(title: String = "New Epic", description: String = "") {
        self.title = title
        self.description = description
    }
}

// MARK: - Helper Functions

func cycleStoryPoints(_ size: inout TShirtSize?) {
    incrementStoryPoints(&size)
}

func incrementStoryPoints(_ size: inout TShirtSize?) {
    if let current = size {
        let sizes = TShirtSize.allCases
        if let index = sizes.firstIndex(of: current), index < sizes.count - 1 {
            size = sizes[index + 1]
        } else {
            size = .xs
        }
    } else {
        size = .xs
    }
}

func decrementStoryPoints(_ size: inout TShirtSize?) {
    if let current = size {
        let sizes = TShirtSize.allCases
        if let index = sizes.firstIndex(of: current), index > 0 {
            size = sizes[index - 1]
        } else {
            size = .xxl
        }
    } else {
        size = .xxl
    }
}

// MARK: - Extensions

extension Color {
    init(hex: String) {
        let hexString = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        var rgb: UInt64 = 0
        Scanner(string: hexString).scanHexInt64(&rgb)
        self.init(red: CGFloat((rgb & 0xFF0000) >> 16) / 255.0,
                  green: CGFloat((rgb & 0x00FF00) >> 8) / 255.0,
                  blue: CGFloat(rgb & 0x0000FF) / 255.0)
    }

    static func hex(_ value: String) -> Color {
        return Color(hex: value)
    }
}

// MARK: - Views

struct EpicCard: View {
    @Binding var epic: Epic
    let onAddStory: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Epic header
            HStack(spacing: 12) {
                Circle()
                    .fill(Color(hex: epic.color))
                    .frame(width: 16, height: 16)

                Button(action: { epic.isExpanded.toggle() }) {
                    Image(systemName: epic.isExpanded ? "chevron.down" : "chevron.right")
                        .font(.headline)
                }
                .buttonStyle(PlainButtonStyle())

                Text(epic.title)
                    .font(.title3)
                    .fontWeight(.semibold)

                Spacer()

                Button(action: onAddStory) {
                    Label("+ Story", systemImage: "plus")
                }
                .buttonStyle(.bordered)

                Text(epic.pointsDisplay)
                    .font(.body)
                    .foregroundColor(epic.isPointsLocked ? .primary : .secondary)
                    .onTapGesture {
                        if !epic.isPointsLocked { cycleStoryPoints(&epic.tShirtSize) }
                    }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color(hex: epic.color).opacity(0.12))

            if !epic.description.isEmpty {
                Text(epic.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .padding(16)
                    .padding(.bottom, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if epic.isExpanded {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("\(epic.stories.count) Story\(epic.stories.count == 1 ? "" : "s")")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button("+ Add Story") { onAddStory() }
                            .buttonStyle(.bordered)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                    Divider()

                    // Horizontal scroll for stories
                    ScrollView(.horizontal, showsIndicators: true) {
                        HStack(alignment: .top, spacing: 12) {
                            ForEach($epic.stories) { $story in
                                StoryCard(story: $story, storyId: story.id, onAddTask: { storyId in
                                    if let index = epic.stories.firstIndex(where: { $0.id == storyId }) {
                                        epic.stories[index].tasks.append(RoadmapTask())
                                    }
                                }, onDelete: { storyId in
                                    epic.stories.removeAll { $0.id == storyId }
                                })
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 4)

                    HStack {
                        ProgressView(value: epic.progress)
                            .progressViewStyle(LinearProgressViewStyle())
                        Text("\(epic.progressPercent)%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .background(Color.secondary.opacity(0.05))
            }
        }
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.08), radius: 3, x: 0, y: 1)
        .contextMenu {
            Button("+ Points") { incrementStoryPoints(&epic.tShirtSize) }
            Button("- Points") { decrementStoryPoints(&epic.tShirtSize) }
            Divider()
            Button("Delete Epic", role: .destructive) { onDelete() }
        }
    }
}

struct StoryCard: View {
    @Binding var story: Story
    let storyId: UUID
    let onAddTask: (UUID) -> Void
    let onDelete: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button(action: { story.isExpanded.toggle() }) {
                    Image(systemName: story.isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(PlainButtonStyle())

                Text(story.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)

                Spacer()

                Capsule()
                    .fill(story.isPointsLocked ? Color.red.opacity(0.2) : Color.secondary.opacity(0.15))
                    .frame(width: 36, height: 18)
                    .contentShape(Capsule())
                    .onTapGesture {
                        if !story.isPointsLocked { cycleStoryPoints(&story.tShirtSize) }
                    }
                    .overlay(
                        Text(story.pointsDisplay)
                            .font(.caption2)
                            .monospacedDigit()
                            .frame(width: 36)
                            .baselineOffset(-0.5)
                    )
            }

            if !story.description.isEmpty {
                Text(story.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            if !story.tasks.isEmpty {
                HStack {
                    ProgressView(value: story.progress)
                        .progressViewStyle(LinearProgressViewStyle())
                        .frame(width: 80, height: 4)
                    Text("\(story.progressPercent)%")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            if story.isExpanded {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array($story.tasks.enumerated()), id: \.element.id) { index, $task in
                        TaskRow(task: $task, onToggle: { $task.wrappedValue.isComplete.toggle() }, onDelete: { story.tasks.remove(at: index) })
                    }
                    Button("+ Add Task") {
                        onAddTask(storyId)
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
                .padding(.top, 6)
            }
        }
        .padding(12)
        .background(Color.yellow.opacity(0.15))
        .cornerRadius(8)
        .fixedSize(horizontal: true, vertical: false)
        .frame(width: 220)
        .contextMenu {
            Button("+ Points") { incrementStoryPoints(&story.tShirtSize) }
            Button("- Points") { decrementStoryPoints(&story.tShirtSize) }
            Divider()
            Button("Delete Story", role: .destructive) { onDelete(storyId) }
        }
    }
}

struct TaskRow: View {
    @Binding var task: RoadmapTask
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onToggle) {
                Image(systemName: task.isComplete ? "checkmark.square.fill" : "square")
                    .foregroundColor(task.isComplete ? .green : .secondary)
            }
            .buttonStyle(PlainButtonStyle())

            Text(task.title)
                .font(.caption)
                .strikethrough(task.isComplete)
                .foregroundColor(task.isComplete ? .secondary : .primary)

            Spacer()

            if let size = task.tShirtSize {
                Button(action: { cycleStoryPoints(&task.tShirtSize) }) {
                    HStack(spacing: 2) {
                        Text(size.displayName)
                            .font(.caption2)
                            .fontWeight(.semibold)
                        Text("\(size.storyPoints)")
                            .font(.caption2)
                    }
                    .frame(width: 50, height: 20)
                    .background(Capsule().fill(Color(hex: size.colorHex).opacity(0.2)))
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                Button(action: { task.tShirtSize = .xs }) {
                    Text("+ Size")
                        .font(.caption2)
                }
                .frame(width: 50, height: 20)
                .buttonStyle(.bordered)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .contextMenu {
            Button("+ Size") { incrementStoryPoints(&task.tShirtSize) }
            Button("- Size") { decrementStoryPoints(&task.tShirtSize) }
            Divider()
            Button("Delete Task", role: .destructive) { onDelete() }
        }
    }
}

struct ContentView: View {
    @State private var epics: [Epic] = {
        var epic = Epic(title: "🚀 User Authentication", description: "Complete login and registration flow with MFA support")

        var story1 = Story(title: "Email Registration", description: "Users can sign up with email and password")
        story1.tasks = [
            RoadmapTask(title: "Email validation", description: "RFC 5322 compliant", tShirtSize: .m, isComplete: true),
            RoadmapTask(title: "Password requirements", tShirtSize: .s, isComplete: true),
            RoadmapTask(title: "Welcome email", tShirtSize: .l, isComplete: false)
        ]

        var story2 = Story(title: "Social Login", description: "Google, Facebook, Apple ID integration")
        story2.tasks = [
            RoadmapTask(title: "Google OAuth", tShirtSize: .m, isComplete: false),
            RoadmapTask(title: "Apple Sign In", tShirtSize: .m, isComplete: false)
        ]
        story2.isExpanded = false

        var story3 = Story(title: "Password Reset", description: "Email-based password recovery")
        story3.tasks = [
            RoadmapTask(title: "Reset token generation", tShirtSize: .s, isComplete: true),
            RoadmapTask(title: "Email delivery", tShirtSize: .xs, isComplete: true)
        ]
        story3.tShirtSize = .m
        story3.isExpanded = false

        var story4 = Story(title: "2FA Setup", description: "TOTP-based two factor authentication")
        story4.tasks = [
            RoadmapTask(title: "QR code generation", tShirtSize: .m, isComplete: false)
        ]
        story4.tShirtSize = .l
        story4.isExpanded = false

        var story5 = Story(title: "Session Management", description: "Token refresh and logout")
        story5.tShirtSize = .s
        story5.isExpanded = false

        var story6 = Story(title: "Account Lockout", description: "Brute force protection")
        story6.tShirtSize = .m
        story6.isExpanded = false

        var story7 = Story(title: "Login Analytics", description: "Track failed attempts and patterns")
        story7.tShirtSize = .xl
        story7.isExpanded = false

        var story8 = Story(title: "Remember Me", description: "Extended session persistence")
        story8.tShirtSize = .s
        story8.isExpanded = false

        var story9 = Story(title: "Device Fingerprinting", description: "Recognize trusted devices")
        story9.tShirtSize = .l
        story9.isExpanded = false

        epic.stories = [story1, story2, story3, story4, story5, story6, story7, story8, story9]
        epic.isExpanded = true

        return [epic]
    }()
    @State private var showingExport = false
    @State private var exportedMarkdown = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Roadmap")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("\(epics.count) Epic\(epics.count == 1 ? "" : "s")")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("+ Add Epic") {
                        epics.append(Epic())
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Export") {
                        exportMarkdown()
                    }
                    .buttonStyle(.bordered)
                }
                .padding()

                LazyVStack(spacing: 16) {
                    ForEach(Array(epics.enumerated()), id: \.element.id) { index, _ in
                        EpicCard(
                            epic: Binding(
                                get: { epics[index] },
                                set: { epics[index] = $0 }
                            ),
                            onAddStory: { epics[index].stories.append(Story()) },
                            onDelete: { epics.remove(at: index) }
                        )
                    }
                }
            }
        }
        .alert("Exported", isPresented: $showingExport) {
            TextEditor(text: $exportedMarkdown)
                .frame(width: 400, height: 300)
            Button("Copy", role: .cancel) {
                NSPasteboard.general.setString(exportedMarkdown, forType: .string)
            }
            Button("OK") {}
        } message: {
            Text("Click Copy to get the markdown.")
        }
    }

    private func exportMarkdown() {
        var markdown = "# Roadmap\n\n"
        for epic in epics {
            markdown += "## \(epic.title)\n\n"
            if !epic.description.isEmpty { markdown += "\(epic.description)\n\n" }
            markdown += "*Progress: \(Int(epic.progress))%*\n\n"
            for story in epic.stories {
                markdown += "### \(story.title)\n\n"
                if !story.description.isEmpty { markdown += "\(story.description)\n\n" }
                markdown += "*Progress: \(Int(story.progress))%*\n\n"
                for task in story.tasks {
                    markdown += "- [\(task.isComplete ? "x" : " ")] \(task.title)"
                    if !task.description.isEmpty { markdown += " - \(task.description)" }
                    if let size = task.tShirtSize { markdown += " (\(size.displayName))" }
                    markdown += "\n"
                }
            }
            markdown += "\n"
        }
        exportedMarkdown = markdown
        showingExport = true
    }
}

@main
struct RoadmapAppApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
