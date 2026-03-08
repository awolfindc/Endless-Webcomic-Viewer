//
//  FeedViewModel.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-06.
//

import Foundation
import Combine

@MainActor
class FeedViewModel: ObservableObject {
    @Published var episodes: [RSSItem] = []
    @Published var isLoading: Bool = false // Our new state tracker
    
    // @MainActor ensures all UI updates happen on the main thread
    @MainActor
    func fetchEpisodes(from urlString: String) async {
        self.isLoading = true // Turn the spinner on
        
        let parser = RSSParser()
        do {
            let results = try await parser.parseFeed(urlString: urlString)
            self.episodes = results.reversed()
        } catch {
            print("Error parsing feed: \(error)")
        }
        
        self.isLoading = false // Turn the spinner off
    }
}
