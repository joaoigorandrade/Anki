import Foundation
import UniformTypeIdentifiers

struct DeckImporter {
    
    enum ImportError: Error, LocalizedError {
        case fileAccessFailed
        case invalidEncoding
        case emptyFile
        
        var errorDescription: String? {
            switch self {
            case .fileAccessFailed:
                return "Could not access the selected file."
            case .invalidEncoding:
                return "The file encoding is not supported (UTF-8 expected)."
            case .emptyFile:
                return "The file appears to be empty."
            }
        }
    }
    
    static func parseCSV(at url: URL) throws -> [(front: String, back: String)] {
        guard url.startAccessingSecurityScopedResource() else {
            throw ImportError.fileAccessFailed
        }
        defer { url.stopAccessingSecurityScopedResource() }
        
        let data = try Data(contentsOf: url)
        guard let content = String(data: data, encoding: .utf8) else {
            throw ImportError.invalidEncoding
        }
        
        return parseCSVContent(content)
    }
    
    static func parseCSVContent(_ content: String) -> [(front: String, back: String)] {
        var newCards: [(String, String)] = []
        var lines = content.components(separatedBy: .newlines).filter { !$0.isEmpty }
        
        guard !lines.isEmpty else { return [] }
        
        // Parse headers to determine mapping
        let headerLine = lines.removeFirst()
        let headers = parseLine(headerLine)
        
        // Identify indices
        let frontIndex = headers.firstIndex { $0.localizedCaseInsensitiveContains("Significado") || $0.localizedCaseInsensitiveContains("Front") || $0.localizedCaseInsensitiveContains("Português") } ?? 0
        let backIndex = headers.firstIndex { $0.localizedCaseInsensitiveContains("Alvo") || $0.localizedCaseInsensitiveContains("Back") || $0.localizedCaseInsensitiveContains("Idioma") } ?? 1
        let detailIndex = headers.firstIndex { $0.localizedCaseInsensitiveContains("Gramatical") || $0.localizedCaseInsensitiveContains("Detalhe") || $0.localizedCaseInsensitiveContains("Note") }
        
        let expectedColumns = headers.count
        
        for line in lines {
            var parts = parseLine(line)
            
            // Fallback for unquoted text with grammatical commas (e.g. "Text, text,Target...")
            if parts.count > expectedColumns {
                let fallbackParts = splitByCommaRespectingSpaces(line)
                if fallbackParts.count == expectedColumns {
                    parts = fallbackParts
                }
            }
            
            if parts.count >= 2 {
                let front = parts.indices.contains(frontIndex) ? parts[frontIndex] : parts[0]
                var back = parts.indices.contains(backIndex) ? parts[backIndex] : parts[1]
                
                if let dIndex = detailIndex, parts.indices.contains(dIndex) {
                    let detail = parts[dIndex]
                    if !detail.isEmpty {
                        back += "\n\n(\(detail))"
                    }
                }
                
                let cleanFront = front.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanBack = back.trimmingCharacters(in: .whitespacesAndNewlines)
                
                if !cleanFront.isEmpty && !cleanBack.isEmpty {
                    newCards.append((cleanFront, cleanBack))
                }
            }
        }
        
        return newCards
    }
    
    private static func parseLine(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var insideQuotes = false
        
        for char in line {
            if char == "\"" {
                insideQuotes.toggle()
            } else if char == "," && !insideQuotes {
                result.append(current)
                current = ""
            } else {
                current.append(char)
            }
        }
        result.append(current)
        
        return result.map { field in
            let trimmed = field.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("\"") && trimmed.hasSuffix("\"") && trimmed.count >= 2 {
                return String(trimmed.dropFirst().dropLast()).replacingOccurrences(of: "\"\"", with: "\"")
            }
            return trimmed
        }
    }
    
    // Heuristic: Try splitting by comma NOT followed by space
    private static func splitByCommaRespectingSpaces(_ line: String) -> [String] {
        return line.split(separator: ",", omittingEmptySubsequences: false).reduce(into: [String]()) { result, substring in
            let s = String(substring)
            if result.isEmpty {
                result.append(s)
            } else {
                if s.hasPrefix(" ") {
                    result[result.count - 1] += "," + s
                } else {
                    result.append(s)
                }
            }
        }
    }
}
