//
//  FeedSettings.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-06.
//

import Foundation
import Combine
import SwiftUI

class FeedSettings: ObservableObject {
    // The list of saved RSS URLs
    @Published var savedFeeds: [String] {
        didSet {
            UserDefaults.standard.set(savedFeeds, forKey: "savedFeeds")
        }
    }
    
    // The currently active URL
    @Published var selectedFeed: String {
        didSet {
            UserDefaults.standard.set(selectedFeed, forKey: "selectedFeed")
        }
    }
    
    init() {
        // Load from storage, or provide Wolf's Journey as the default fallback
        let defaultFeed = "https://wolfsjourney.com/rss"
        self.savedFeeds = UserDefaults.standard.stringArray(forKey: "savedFeeds") ?? [defaultFeed]
        self.selectedFeed = UserDefaults.standard.string(forKey: "selectedFeed") ?? defaultFeed
    }
    
    func addFeed(_ urlString: String) {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !savedFeeds.contains(trimmed) else { return }
        savedFeeds.append(trimmed)
    }
    
    func removeFeeds(at offsets: IndexSet) {
        savedFeeds.remove(atOffsets: offsets)
        // If they delete the active feed, reset to the first available one
        if !savedFeeds.contains(selectedFeed), let first = savedFeeds.first {
            selectedFeed = first
        }
    }
}
