//
//  CachedComicImage.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-07.
//

import SwiftUI

struct CachedComicImage: View {
    let url: URL
    @State private var phase: LoadPhase = .loading
    
    enum LoadPhase {
        case loading
        case success(Image)
        case failure
    }
    
    var body: some View {
        Group {
            switch phase {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 400)
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
            case .failure:
                Text("Image failed to load")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 400)
                    .background(Color.black)
            }
        }
        .task {
            await loadImage()
        }
    }
    
    private func loadImage() async {
        let urlString = url.absoluteString
        
        // 1. Check the local cache first
        if let cachedData = ImageCache.shared.get(forKey: urlString),
           let image = imageFromData(cachedData) {
            self.phase = .success(image)
            return
        }
        
        // 2. If not cached, fetch from the network
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let image = imageFromData(data) {
                // Save it for next time!
                ImageCache.shared.set(data, forKey: urlString)
                self.phase = .success(image)
            } else {
                self.phase = .failure
            }
        } catch {
            self.phase = .failure
        }
    }
    
    // MARK: - Multiplatform Image Conversion
    // Converts raw data into the correct image format based on the operating system
    private func imageFromData(_ data: Data) -> Image? {
        #if os(iOS)
        if let uiImage = UIImage(data: data) {
            return Image(uiImage: uiImage)
        }
        #elseif os(macOS)
        if let nsImage = NSImage(data: data) {
            return Image(nsImage: nsImage)
        }
        #endif
        return nil
    }
}
