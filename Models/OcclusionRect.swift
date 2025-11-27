import Foundation

struct OcclusionRect: Codable, Identifiable, Hashable {
    var id: UUID
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var label: String

    init(x: Double, y: Double, width: Double, height: Double, label: String = "") {
        self.id = UUID()
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.label = label
    }
}
