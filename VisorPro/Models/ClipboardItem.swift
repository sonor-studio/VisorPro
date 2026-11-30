import Foundation

struct ClipboardItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var text: String
    var app: String
    var folder: String?
    var size: String
    var timestamp: Date
    var isMasked: Bool?
    var rtfData: Data? = nil
    var htmlData: Data? = nil
    var imageData: Data? = nil
    var pasteboardData: [String: Data]? = nil
    var pasteboardTypes: [String]? = nil
}
