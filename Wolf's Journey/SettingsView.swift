//
//  SettingsView.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-06.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: FeedSettings
    @State private var newFeedURL: String = ""
    
    var body: some View {
        Form {
            Section(header: Text("Add New Webcomic Feed")) {
                HStack {
                    TextField("https://...", text: $newFeedURL)
                        // These modifiers are now safely isolated for mobile devices
                        #if os(iOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled(true)
                    
                    Button("Add") {
                        settings.addFeed(newFeedURL)
                        newFeedURL = ""
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newFeedURL.isEmpty)
                }
            }
            
            Section(header: Text("Saved Feeds"), footer: Text("Tap a feed to set it as your active comic.")) {
                List {
                    ForEach(settings.savedFeeds, id: \.self) { feed in
                        HStack {
                            Text(feed)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            
                            Spacer()
                            
                            if feed == settings.selectedFeed {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                                    .bold()
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            settings.selectedFeed = feed
                        }
                    }
                    .onDelete(perform: settings.removeFeeds)
                }
            }
        }
        .navigationTitle("Settings")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environmentObject(FeedSettings())
    }
}
