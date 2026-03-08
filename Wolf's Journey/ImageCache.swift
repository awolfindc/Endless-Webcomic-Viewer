//
//  ImageCache.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-07.
//

import Foundation

class ImageCache {
    static let shared = ImageCache()
    
    // NSCache automatically clears itself if the device runs low on memory!
    private let cache = NSCache<NSString, NSData>()
    
    func get(forKey key: String) -> Data? {
        cache.object(forKey: key as NSString) as Data?
    }
    
    func set(_ data: Data, forKey key: String) {
        cache.setObject(data as NSData, forKey: key as NSString)
    }
}
