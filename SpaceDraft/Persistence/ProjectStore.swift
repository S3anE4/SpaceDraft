import Foundation
import Combine

/// 本機空間專案儲存庫（以獨立 JSON 檔案保存於 Documents/Projects）
@MainActor
final class ProjectStore: ObservableObject {
    @Published private(set) var projects: [SpaceProject] = []

    private let directoryURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(directoryURL: URL? = nil) {
        if let directoryURL {
            self.directoryURL = directoryURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.directoryURL = docs.appendingPathComponent("Projects", isDirectory: true)
        }

        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder.dateEncodingStrategy = .iso8601

        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601

        ensureDirectoryExists()
        loadAll()

        // 首次啟動自動建立範例空間，方便無 LiDAR 裝置與審核體驗
        if projects.isEmpty {
            let demo = DemoProjectFactory.makeSampleApartment()
            save(demo)
        }
    }

    func save(_ project: SpaceProject) {
        var updated = project
        updated.updatedAt = Date()

        if let index = projects.firstIndex(where: { $0.id == updated.id }) {
            projects[index] = updated
        } else {
            projects.insert(updated, at: 0)
        }
        projects.sort { $0.updatedAt > $1.updatedAt }
        persist(updated)
    }

    func delete(id: UUID) {
        projects.removeAll { $0.id == id }
        let fileURL = fileURL(for: id)
        try? FileManager.default.removeItem(at: fileURL)
    }

    func duplicate(id: UUID) {
        guard var copy = projects.first(where: { $0.id == id }) else { return }
        copy.id = UUID()
        copy.name = "\(copy.name) 副本"
        copy.createdAt = Date()
        copy.updatedAt = Date()
        copy.isDemo = false
        save(copy)
    }

    func resetDemoProject() {
        let demo = DemoProjectFactory.makeSampleApartment()
        save(demo)
    }

    func project(for id: UUID) -> SpaceProject? {
        projects.first { $0.id == id }
    }

    // MARK: - Private

    private func ensureDirectoryExists() {
        try? FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )
    }

    private func fileURL(for id: UUID) -> URL {
        directoryURL.appendingPathComponent("\(id.uuidString).json")
    }

    private func loadAll() {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: nil
        ) else {
            return
        }
        var loaded: [SpaceProject] = []
        for url in urls where url.pathExtension.lowercased() == "json" {
            if let data = try? Data(contentsOf: url),
               let project = try? decoder.decode(SpaceProject.self, from: data) {
                loaded.append(project)
            }
        }
        projects = loaded.sorted { $0.updatedAt > $1.updatedAt }
    }

    private func persist(_ project: SpaceProject) {
        ensureDirectoryExists()
        guard let data = try? encoder.encode(project) else { return }
        try? data.write(to: fileURL(for: project.id), options: .atomic)
    }
}
