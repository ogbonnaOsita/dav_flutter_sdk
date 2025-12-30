//
//  MediaPickerModels.swift
//  Pods
//
//  Created by admin on 6/11/25.
//

import Foundation
import UIKit
import AVFoundation
import Photos


// MARK: - Media Picker Error
enum MediaPickerError: Error {
    case permissionDenied(String)
    case notAvailable(String)
    case cancelled
    case processingFailed(String)
    case noViewController
    case internalError(String)
    
    var localizedDescription: String {
        switch self {
        case .permissionDenied(let message):
            return message
        case .notAvailable(let message):
            return message
        case .cancelled:
            return "User cancelled"
        case .processingFailed(let message):
            return message
        case .noViewController:
            return "No view controller available"
        case .internalError(let message):
            return message
        }
    }
    
    /// Convert to string for Flutter result
    var asString: String {
        return localizedDescription
    }
}

// MARK: Image Format
enum ImageFormat {
    case jpeg
    case png
    
    var mimeType: String {
        switch self {
        case .jpeg: return "image/jpeg"
        case .png: return "image/png"
        }
    }
    
    var fileExtension: String {
        switch self {
        case .jpeg: return "jpg"
        case .png: return "png"
        }
    }
    
    static func from (string: String) -> ImageFormat {
        return string.lowercased() == "png" ? .png : .jpeg
    }
}

// MARK: - Image Picker Options
struct ImagePickerOptions {
    let quality: CGFloat?
    let maxWidth: CGFloat?
    let maxHeight: CGFloat?
    let includeBase64: Bool
    let format: ImageFormat
    
    init(
        quality: CGFloat? = nil,
        maxWidth: CGFloat? = nil,
        maxHeight: CGFloat? = nil,
        includeBase64: Bool = false,
        format: ImageFormat = .jpeg
    ) {
        self.quality = quality
        self.maxWidth = maxWidth
        self.maxHeight = maxHeight
        self.includeBase64 = includeBase64
        self.format = format
    }
    
    /// Parse options from Flutter method call arguments
    static func from(arguments: [String: Any]) -> ImagePickerOptions {
        let quality = (arguments["quality"] as? NSNumber).map { CGFloat(truncating: $0) }
        let maxW = (arguments["maxWidth"] as? NSNumber).map { CGFloat(truncating: $0) }
        let maxH = (arguments["maxHeight"] as? NSNumber).map { CGFloat(truncating: $0) }
        let includeBase64 = (arguments["includeBase64"] as? Bool) ?? false
        let formatString = (arguments["format"] as? String) ?? "jpeg"
        let format = ImageFormat.from(string: formatString)
        
        return ImagePickerOptions(
            quality: quality,
            maxWidth: maxW,
            maxHeight: maxH,
            includeBase64: includeBase64,
            format: format
        )
    }
}

// MARK: - Single Image Result
struct ImagePickerResult {
    let image: [String: Any]?
    let error: String?
    
    var asDictionary: [String: Any] {
        if let error = error {
            return ["error": error]
        }
        return image ?? ["error": "no_image"]
    }
    
    static func success(_ image: [String: Any]) -> ImagePickerResult {
        return ImagePickerResult(image: image, error: nil)
    }
    
    static func failure(_ error: String) -> ImagePickerResult {
        return ImagePickerResult(image: nil, error: error)
    }
}


// MARK: - Multiple Images Result
struct MultipleImagePickerResult {
    let images: [[String: Any]]
    let totalSelected: Int
    let successCount: Int
    let failedIndices: [Int]
    let errors: [String]
    
    var asDictionary: [String: Any] {
        return [
            "images": images,
            "totalSelected": totalSelected,
            "successCount": successCount,
            "failedCount": totalSelected - successCount,
            "failedIndices": failedIndices,
            "errors": errors
        ]
    }
    
    /// For backward compatibility - just return images array
    var asLegacyArray: [[String: Any]] {
        return images
    }
    
    static func cancelled() -> MultipleImagePickerResult {
        return MultipleImagePickerResult(
            images: [],
            totalSelected: 0,
            successCount: 0,
            failedIndices: [],
            errors: ["User cancelled"]
        )
    }
    
    static func empty(totalSelected: Int, error: String) -> MultipleImagePickerResult {
        return MultipleImagePickerResult(
            images: [],
            totalSelected: totalSelected,
            successCount: 0,
            failedIndices: Array(0..<totalSelected),
            errors: [error]
        )
    }
}


// MARK: - Permission Status
enum MediaPermissionStatus {
    case authorized
    case denied
    case restricted
    case notDetermined
    
    static func from(camera status: AVAuthorizationStatus) -> MediaPermissionStatus {
        switch status {
        case .authorized: return .authorized
        case .denied: return .denied
        case .restricted: return .restricted
        case .notDetermined: return .notDetermined
        @unknown default: return .denied
        }
    }
    
    static func from(photoLibrary status: PHAuthorizationStatus) -> MediaPermissionStatus {
        switch status {
        case .authorized, .limited: return .authorized
        case .denied: return .denied
        case .restricted: return .restricted
        case .notDetermined: return .notDetermined
        @unknown default: return .denied
        }
    }
}


