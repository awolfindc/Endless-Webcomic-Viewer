//
//  RSSParser.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-06.
//

import Foundation

// MARK: - Data Model
struct RSSItem: Identifiable {
    let id = UUID()
    let title: String
    let link: String
    let directImageURL: URL? // Our new property
}

// MARK: - Parser Engine
class RSSParser: NSObject, XMLParserDelegate {
    private var items: [RSSItem] = []
    
    private var currentElement = ""
    private var currentTitle = ""
    private var currentLink = ""
    private var currentContent = ""
    private var isInsideItem = false
    
    func parseFeed(urlString: String) async throws -> [RSSItem] {
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        
        self.items = []
        
        let (data, _) = try await URLSession.shared.data(from: url)
        let parser = XMLParser(data: data)
        parser.delegate = self
        
        if parser.parse() {
            return items
        } else {
            throw parser.parserError ?? URLError(.badServerResponse)
        }
    }
    
    // MARK: - Delegate Methods
    
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        currentElement = elementName
        if currentElement == "item" {
            isInsideItem = true
            currentTitle = ""
            currentLink = ""
            currentContent = ""
        }
    }
    
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard isInsideItem else { return }
        switch currentElement {
        case "title": currentTitle += string
        case "link": currentLink += string
        case "description", "content:encoded": currentContent += string
        default: break
        }
    }
    
    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        guard isInsideItem else { return }
        if let htmlString = String(data: CDATABlock, encoding: .utf8) {
            currentContent += htmlString
        }
    }
    
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "item" {
            // Clean the link first so we can pass it into the extractor
            let cleanLink = currentLink.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // We now pass BOTH the HTML content and the baseLink!
            let foundImageURL = extractDirectImage(from: currentContent, baseLink: cleanLink)
            
            let item = RSSItem(
                title: currentTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                link: cleanLink, // Use the cleaned link here too
                directImageURL: foundImageURL
            )
            items.append(item)
            isInsideItem = false
        }
    }

    // MARK: - Direct Image Extraction
    
    private func extractDirectImage(from htmlString: String, baseLink: String) -> URL? {
        let pattern = "<img[^>]+src\\s*=\\s*[\"']([^\"']+)[\"']"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        
        // Find EVERY image in the XML description
        let matches = regex.matches(in: htmlString, range: NSRange(htmlString.startIndex..., in: htmlString))
        
        for match in matches {
            guard let range = Range(match.range(at: 1), in: htmlString) else { continue }
            let path = String(htmlString[range])
            
            // TRAP 1: Skip invisible tracking pixels
            let lowerPath = path.lowercased()
            if lowerPath.contains("feedburner") || lowerPath.contains("doubleclick") || lowerPath.contains("1x1") {
                continue
            }
            
            // TRAP 2: App Transport Security (Upgrade HTTP to HTTPS)
            var securePath = path
            if securePath.hasPrefix("http://") {
                securePath = securePath.replacingOccurrences(of: "http://", with: "https://")
            }
            
            // Standard formatting
            if securePath.starts(with: "https://") {
                return URL(string: securePath)
            } else if securePath.starts(with: "//") {
                return URL(string: "https:" + securePath)
            } else if let host = URL(string: baseLink)?.host {
                let cleanPath = securePath.hasPrefix("/") ? String(securePath.dropFirst()) : securePath
                return URL(string: "https://\(host)/\(cleanPath)")
            }
            
            return URL(string: securePath)
        }
        
        return nil // Fall back to the HTML scraper ONLY if no valid images exist
    }
}
