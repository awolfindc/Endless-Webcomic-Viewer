//
//  ContentView.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-06.
//

import SwiftUI

// MARK: - Main Application View
struct ContentView: View {
    @StateObject private var viewModel = FeedViewModel()
    @StateObject private var settings = FeedSettings()
    @State private var jumpToPage: String = ""

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ZStack(alignment: .bottom) {
                    
                    // Base Background
                    Color.black.ignoresSafeArea()
                    
                    // Main Feed Area with Loading State
                    Group {
                        if viewModel.isLoading && viewModel.episodes.isEmpty {
                            VStack(spacing: 15) {
                                ProgressView()
                                    .controlSize(.large)
                                    .tint(.white)
                                Text("Fetching comics...")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            ScrollView {
                                LazyVStack(spacing: 0) {
                                    ForEach(viewModel.episodes) { episode in
                                        EpisodeRowView(episode: episode)
                                            .id(episode.id)
                                    }
                                }
                                .padding(.bottom, 100)
                            }
                            .refreshable {
                                await viewModel.fetchEpisodes(from: settings.selectedFeed)
                            }
                            .scrollDismissesKeyboard(.immediately)
                        }
                    }
                    
                    // MARK: - Navigation Control Bar
                    HStack {
                        Button("EARLIEST") {
                            if let firstComic = viewModel.episodes.last {
                                withAnimation { proxy.scrollTo(firstComic.id, anchor: .top) }
                            }
                        }
                        .font(.caption).bold().foregroundColor(.white)
                        
                        Spacer()
                        
                        HStack(spacing: 5) {
                            TextField("#", text: $jumpToPage)
                                #if os(iOS)
                                .keyboardType(.numberPad)
                                #endif
                                .multilineTextAlignment(.center)
                                .frame(width: 45, height: 35)
                                .background(Color.white.opacity(0.2))
                                .cornerRadius(8)
                                .foregroundColor(.white)
                            
                            Button("GO") {
                                jumpToSpecificPage(proxy: proxy)
                            }
                            .font(.caption).bold().foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.blue)
                            .cornerRadius(8)
                        }
                        
                        Spacer()
                        
                        Button("LATEST") {
                            if let latestComic = viewModel.episodes.first {
                                withAnimation { proxy.scrollTo(latestComic.id, anchor: .top) }
                            }
                        }
                        .font(.caption).bold().foregroundColor(.white)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 15)
                    .background {
                        Color.black.opacity(0.80).ignoresSafeArea(edges: .bottom)
                    }
                }
            }
            .preferredColorScheme(.dark)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                // Universal Dynamic Title
                ToolbarItem(placement: .principal) {
                    Text(dynamicTitle(for: settings.selectedFeed))
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .tracking(2)
                }
                
                // Settings Icon
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink(destination: SettingsView().environmentObject(settings)) {
                        Image(systemName: "gearshape")
                            .foregroundColor(.white)
                    }
                }
            }
        }
        .task(id: settings.selectedFeed) {
            await viewModel.fetchEpisodes(from: settings.selectedFeed)
        }
    }
    
    // MARK: - Helper Functions
    
    private func jumpToSpecificPage(proxy: ScrollViewProxy) {
        #if os(iOS)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #endif
        
        guard !jumpToPage.isEmpty else { return }
        
        let pattern = "\\b\(jumpToPage)\\b"
        
        if let targetEpisode = viewModel.episodes.first(where: {
            $0.title.range(of: pattern, options: .regularExpression) != nil
        }) {
            withAnimation {
                proxy.scrollTo(targetEpisode.id, anchor: .top)
            }
        }
        
        jumpToPage = ""
    }
    
    private func dynamicTitle(for urlString: String) -> String {
        guard let host = URL(string: urlString)?.host else {
            return "WEBCOMIC"
        }
        
        let cleanName = host.replacingOccurrences(of: "www.", with: "")
            .components(separatedBy: ".")
            .first ?? "COMIC"
        
        return cleanName.uppercased()
    }
}

// MARK: - Episode Row View
struct EpisodeRowView: View {
    let episode: RSSItem
    @State private var scrapedImageURL: URL?
    @State private var isScraping = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            
            // Title Bar & Action Buttons
            HStack {
                Text(episode.title)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.gray)
                
                Spacer()
                
                // Open in Safari Button
                if let url = URL(string: episode.link) {
                    Link(destination: url) {
                        Image(systemName: "safari")
                            .font(.body)
                            .foregroundColor(.blue)
                    }
                    .padding(.trailing, 12)
                }
                
                // Share Button
                ShareLink(
                    item: URL(string: episode.link) ?? URL(string: "https://example.com")!,
                    subject: Text("Check out this comic page!"),
                    message: Text("Read \(episode.title).")
                ) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.body)
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 10)
            .background(Color.black)
            
            // Image Content
            if isScraping {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 400)
                    .background(Color.black)
            } else if let imageURL = scrapedImageURL {
                CachedComicImage(url: imageURL)
            } else {
                Text("Could not find comic on page")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 400)
                    .background(Color.black)
            }
        }
        .task {
            // HYBRID LOGIC: Check the feed data first
            if let directURL = episode.directImageURL {
                self.scrapedImageURL = directURL
                await MainActor.run { isScraping = false }
            } else {
                await scrapeImageFromHTML()
            }
        }
    }
    
    // MARK: - Scraping Engine
    
    private func scrapeImageFromHTML() async {
        guard let url = URL(string: episode.link) else {
            isScraping = false
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let htmlString = String(data: data, encoding: .utf8) {
                self.scrapedImageURL = extractMainComicImage(from: htmlString, baseLink: episode.link)
            }
        } catch {
            print("Error scraping HTML: \(error)")
        }
        await MainActor.run { isScraping = false }
    }
    
    // Agnostic HTML Extraction with Site-Specific Rules
        private func extractMainComicImage(from htmlString: String, baseLink: String) -> URL? {
            let imgPattern = "<img[^>]+>"
            guard let imgRegex = try? NSRegularExpression(pattern: imgPattern, options: .caseInsensitive) else { return nil }
            
            let matches = imgRegex.matches(in: htmlString, range: NSRange(htmlString.startIndex..., in: htmlString))
            var smartFallbackPath: String? = nil
            
            for match in matches {
                guard let range = Range(match.range, in: htmlString) else { continue }
                let imgTag = String(htmlString[range])
                
                let srcPattern = "src\\s*=\\s*[\"']([^\"']+)[\"']"
                if let srcRegex = try? NSRegularExpression(pattern: srcPattern, options: .caseInsensitive),
                   let srcMatch = srcRegex.firstMatch(in: imgTag, range: NSRange(imgTag.startIndex..., in: imgTag)),
                   let srcRange = Range(srcMatch.range(at: 1), in: imgTag) {
                    
                    let path = String(imgTag[srcRange])
                    
                    // 1. Site-Specific Rules (Backend Only)
                    // Safely restores the highly accurate targeting for this specific feed
                    if path.contains("FA_SIZE/") {
                        if path.starts(with: "http") { return URL(string: path) }
                        if let host = URL(string: baseLink)?.host { return URL(string: "https://\(host)/" + path) }
                        return URL(string: "https://wolfsjourney.com/" + path)
                    }
                    
                    // 2. Universal Fallback
                    if imgTag.contains("center") || imgTag.contains("comic") {
                        let lowerPath = path.lowercased()
                        if !lowerPath.contains("logo") && !lowerPath.contains("banner") && !lowerPath.contains("header") {
                            if smartFallbackPath == nil {
                                smartFallbackPath = path
                            }
                        }
                    }
                }
            }
            
            // 3. Process the Fallback
            if let path = smartFallbackPath {
                if path.starts(with: "http") { return URL(string: path) }
                if let host = URL(string: baseLink)?.host {
                    let cleanPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
                    return URL(string: "https://\(host)/\(cleanPath)")
                }
                return URL(string: path)
            }
            
            return nil
        }
}

#Preview {
    ContentView()
}
