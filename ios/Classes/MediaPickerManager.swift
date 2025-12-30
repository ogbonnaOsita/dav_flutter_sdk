//
//  MediaPickerManager.swift
//  Pods
//
//  Created by admin on 6/11/25.
//


import AVFoundation
import Flutter
import Photos
import PhotosUI
import UIKit

// MARK: - Media Picker Delegate Protocol
protocol MediaPickerManagerDelegate: AnyObject {
    func log(_ message: String, level: String)
    func getTopViewController() -> UIViewController?
}

// MARK: - Media Picker Manager
class MediaPickerManager: NSObject {
    
    // MARK: - Properties
    weak var delegate: MediaPickerManagerDelegate?
    
    private var imagePickerCompletion: ((ImagePickerResult) -> Void)?
    private var multipleImagePickerCompletion: ((MultipleImagePickerResult) -> Void)?
    
    private var singleImagePickerOptions: ImagePickerOptions?
    private var multipleImagePickerOptions: ImagePickerOptions?
    
    private var imageLoadingTimeouts: [DispatchWorkItem] = []
    
    // MARK: - Initialization
    override init() {
        super.init()
    }
    
    // MARK: - Public Interface
    
    /// Open device camera
    func openCamera(
        options: ImagePickerOptions,
        completion: @escaping (Result<[String: Any], MediaPickerError>) -> Void
    ) {
        log("Opening camera with options", level: "info")
        
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        let permissionStatus = MediaPermissionStatus.from(camera: status)
        
        switch permissionStatus {
        case .denied, .restricted:
            completion(.failure(.permissionDenied("Camera permission denied")))
            return
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted {
                    self?.presentCameraPicker(options: options, completion: completion)
                } else {
                    completion(.failure(.permissionDenied("Camera access denied")))
                }
            }
        case .authorized:
            presentCameraPicker(options: options, completion: completion)
        }
    }
    
    /// Open photo library picker
    func openImagePicker(
        selectionLimit: Int = 1,
        options: ImagePickerOptions,
        completion: @escaping (Result<[[String: Any]], MediaPickerError>) -> Void
    ) {
        log("Opening image picker with selectionLimit: \(selectionLimit)", level: "info")
        
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        let permissionStatus = MediaPermissionStatus.from(photoLibrary: status)
        
        switch permissionStatus {
        case .denied, .restricted:
            completion(.failure(.permissionDenied("Photo library permission denied")))
            return
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] _ in
                self?.presentPhotoPicker(
                    selectionLimit: selectionLimit,
                    options: options,
                    completion: completion
                )
            }
        case .authorized:
            presentPhotoPicker(
                selectionLimit: selectionLimit,
                options: options,
                completion: completion
            )
        }
    }
    
    /// Request camera permission
    func requestCameraPermission(completion: @escaping (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .video, completionHandler: completion)
    }
    
    /// Check camera permission
    func checkCameraPermission() -> Bool {
        return AVCaptureDevice.authorizationStatus(for: .video) == .authorized
    }
    
    /// Request photo library permission
    func requestPhotoLibraryPermission(completion: @escaping (Bool) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
            completion(status == .authorized || status == .limited)
        }
    }
    
    /// Check photo library permission
    func checkPhotoLibraryPermission() -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        return status == .authorized || status == .limited
    }
    
    // MARK: - Private Methods
    
    private func presentCameraPicker(
        options: ImagePickerOptions,
        completion: @escaping (Result<[String: Any], MediaPickerError>) -> Void
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                completion(.failure(.notAvailable("Camera not available")))
                return
            }
            
            let picker = UIImagePickerController()
            picker.sourceType = .camera
            picker.mediaTypes = ["public.image"]
            picker.delegate = self
            
            self.singleImagePickerOptions = options
            self.imagePickerCompletion = { result in
                if let error = result.error {
                    if error == "cancelled" {
                        completion(.failure(.cancelled))
                    } else {
                        completion(.failure(.processingFailed(error)))
                    }
                } else if let image = result.image {
                    completion(.success(image))
                } else {
                    completion(.failure(.processingFailed("No image captured")))
                }
            }
            
            guard let topVC = self.delegate?.getTopViewController() else {
                completion(.failure(.noViewController))
                return
            }
            
            topVC.present(picker, animated: true)
        }
    }
    
    private func presentPhotoPicker(
        selectionLimit: Int,
        options: ImagePickerOptions,
        completion: @escaping (Result<[[String: Any]], MediaPickerError>) -> Void
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            if #available(iOS 14, *) {
                self.presentModernPHPicker(
                    selectionLimit: selectionLimit,
                    options: options,
                    completion: completion
                )
            } else {
                self.presentLegacyPicker(
                    options: options,
                    completion: completion
                )
            }
        }
    }
    
    @available(iOS 14, *)
    private func presentModernPHPicker(
        selectionLimit: Int,
        options: ImagePickerOptions,
        completion: @escaping (Result<[[String: Any]], MediaPickerError>) -> Void
    ) {
        var config = PHPickerConfiguration(photoLibrary: PHPhotoLibrary.shared())
        config.filter = .images
        config.selectionLimit = selectionLimit
        
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        
        self.multipleImagePickerOptions = options
        self.multipleImagePickerCompletion = { result in
            if result.successCount > 0 {
                completion(.success(result.images))
            } else if result.errors.isEmpty {
                completion(.failure(.cancelled))
            } else {
                completion(.failure(.processingFailed(result.errors.first ?? "Unknown error")))
            }
        }
        
        guard let topVC = self.delegate?.getTopViewController() else {
            completion(.failure(.noViewController))
            return
        }
        
        topVC.present(picker, animated: true)
    }
    
    private func presentLegacyPicker(
        options: ImagePickerOptions,
        completion: @escaping (Result<[[String: Any]], MediaPickerError>) -> Void
    ) {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            completion(.failure(.notAvailable("Photo library not available")))
            return
        }
        
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.mediaTypes = ["public.image"]
        picker.delegate = self
        
        self.singleImagePickerOptions = options
        self.imagePickerCompletion = { result in
            if let error = result.error {
                if error == "cancelled" {
                    completion(.failure(.cancelled))
                } else {
                    completion(.failure(.processingFailed(error)))
                }
            } else if let image = result.image {
                completion(.success([image]))
            } else {
                completion(.failure(.processingFailed("No image selected")))
            }
        }
        
        guard let topVC = self.delegate?.getTopViewController() else {
            completion(.failure(.noViewController))
            return
        }
        
        topVC.present(picker, animated: true)
    }
    
    // MARK: - Image Processing
    
    private func buildImageResult(
        from info: [UIImagePickerController.InfoKey: Any],
        options: ImagePickerOptions
    ) -> [String: Any]? {
        guard let image = info[.originalImage] as? UIImage else { return nil }
        
        // Calculate target size with correct aspect ratio
        let targetSize: CGSize = {
            var w = image.size.width
            var h = image.size.height
            
            var scale: CGFloat = 1.0
            
            if let maxW = options.maxWidth, w > maxW {
                scale = min(scale, maxW / w)
            }
            if let maxH = options.maxHeight, h > maxH {
                scale = min(scale, maxH / h)
            }
            
            w = w * scale
            h = h * scale
            
            return CGSize(width: max(1, w), height: max(1, h))
        }()
        
        // Resize image using modern API
        let resizedImage: UIImage = {
            if targetSize != image.size {
                let renderer = UIGraphicsImageRenderer(size: targetSize)
                return renderer.image { context in
                    image.draw(in: CGRect(origin: .zero, size: targetSize))
                }
            }
            return image
        }()
        
        // Generate image data in requested format
        let imageData: Data?
        
        switch options.format {
        case .jpeg:
            let quality = options.quality ?? 0.9
            imageData = resizedImage.jpegData(compressionQuality: max(0.0, min(1.0, quality)))
        case .png:
            imageData = resizedImage.pngData()
        }
        
        guard let data = imageData else {
            log("Failed to generate image data", level: "error")
            return nil
        }
        
        // Create unique filename
        let timestamp = Int(Date().timeIntervalSince1970)
        let uniqueId = UUID().uuidString.prefix(8)
        let fileName = "IMG_\(timestamp)_\(uniqueId).\(options.format.fileExtension)"
        let tmpURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(fileName)
        
        // Write to temporary directory
        do {
            try data.write(to: tmpURL)
        } catch {
            log("Failed to write image: \(error.localizedDescription)", level: "error")
            return nil
        }
        
        // Build result dictionary
        var result: [String: Any] = [
            "uri": tmpURL.absoluteString,
            "width": Int(resizedImage.size.width),
            "height": Int(resizedImage.size.height),
            "fileSize": data.count,
            "fileName": fileName,
            "type": options.format.mimeType,
        ]
        
        if options.includeBase64 {
            result["base64"] = data.base64EncodedString()
        }
        
        return result
    }
    
    // MARK: - Cleanup
    
    private func cleanupState() {
        imagePickerCompletion = nil
        multipleImagePickerCompletion = nil
        singleImagePickerOptions = nil
        multipleImagePickerOptions = nil
        
        imageLoadingTimeouts.forEach { $0.cancel() }
        imageLoadingTimeouts.removeAll()
    }
    
    // MARK: - Logging Helper
    
    private func log(_ message: String, level: String = "debug") {
        delegate?.log("[MediaPicker] \(message)", level: level)
    }
}

// MARK: - UIImagePickerControllerDelegate
extension MediaPickerManager: UINavigationControllerDelegate, UIImagePickerControllerDelegate {
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        log("User cancelled image picker", level: "info")
        
        picker.dismiss(animated: true) { [weak self] in
            guard let self = self else { return }
            
            if let completion = self.imagePickerCompletion {
                completion(ImagePickerResult.failure("cancelled"))
            }
            
            if let completion = self.multipleImagePickerCompletion {
                completion(MultipleImagePickerResult.cancelled())
            }
            
            self.cleanupState()
        }
    }
    
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        log("Image picker finished with selection", level: "info")
        
        guard let options = singleImagePickerOptions else {
            log("No options cached", level: "error")
            picker.dismiss(animated: true) { [weak self] in
                self?.imagePickerCompletion?(ImagePickerResult.failure("internal_error"))
                self?.cleanupState()
            }
            return
        }
        
        let result = buildImageResult(from: info, options: options)
        
        picker.dismiss(animated: true) { [weak self] in
            guard let self = self else { return }
            
            if let completion = self.imagePickerCompletion {
                if let image = result {
                    completion(ImagePickerResult.success(image))
                } else {
                    completion(ImagePickerResult.failure("failed_to_process_image"))
                }
            }
            
            self.cleanupState()
        }
    }
}

// MARK: - PHPickerViewControllerDelegate
@available(iOS 14, *)
extension MediaPickerManager: PHPickerViewControllerDelegate {
    
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        log("PHPicker completed with \(results.count) results", level: "info")
        picker.dismiss(animated: true)
        
        guard let options = multipleImagePickerOptions else {
            log("No options cached for PHPicker", level: "error")
            multipleImagePickerCompletion?(
                MultipleImagePickerResult.empty(
                    totalSelected: results.count,
                    error: "Internal error: No picker options"
                )
            )
            cleanupState()
            return
        }
        
        // Handle empty selection
        if results.isEmpty {
            log("No images selected", level: "info")
            multipleImagePickerCompletion?(MultipleImagePickerResult.cancelled())
            cleanupState()
            return
        }
        
        let group = DispatchGroup()
        var images: [[String: Any]?] = Array(repeating: nil, count: results.count)
        var errors: [String] = []
        var failedIndices: [Int] = []
        let imageLock = NSLock()
        
        for (index, item) in results.enumerated() {
            group.enter()
            log("Loading image \(index + 1) of \(results.count)", level: "debug")
            
            // Setup timeout
            let timeoutWork = DispatchWorkItem { [weak self] in
                let errorMsg = "Image \(index + 1): Loading timeout (30s)"
                self?.log(errorMsg, level: "warning")
                
                imageLock.lock()
                errors.append(errorMsg)
                failedIndices.append(index)
                imageLock.unlock()
                
                group.leave()
            }
            
            imageLoadingTimeouts.append(timeoutWork)
            DispatchQueue.global().asyncAfter(deadline: .now() + 30, execute: timeoutWork)
            
            let typeIdentifier = item.itemProvider.registeredTypeIdentifiers.first ?? "public.image"
            
            item.itemProvider.loadFileRepresentation(forTypeIdentifier: typeIdentifier) { [weak self] url, error in
                guard let self = self else {
                    group.leave()
                    return
                }
                
                timeoutWork.cancel()
                defer { group.leave() }
                
                if let error = error {
                    let errorMsg = "Image \(index + 1): \(error.localizedDescription)"
                    self.log(errorMsg, level: "error")
                    
                    imageLock.lock()
                    errors.append(errorMsg)
                    failedIndices.append(index)
                    imageLock.unlock()
                    return
                }
                
                guard let url = url else {
                    let errorMsg = "Image \(index + 1): No URL returned"
                    self.log(errorMsg, level: "error")
                    
                    imageLock.lock()
                    errors.append(errorMsg)
                    failedIndices.append(index)
                    imageLock.unlock()
                    return
                }
                
                // Load image from file URL
                guard let imageData = try? Data(contentsOf: url),
                      let image = UIImage(data: imageData) else {
                    let errorMsg = "Image \(index + 1): Could not load image from file"
                    self.log(errorMsg, level: "error")
                    
                    imageLock.lock()
                    errors.append(errorMsg)
                    failedIndices.append(index)
                    imageLock.unlock()
                    return
                }
                
                // Process the image
                let info: [UIImagePickerController.InfoKey: Any] = [.originalImage: image]
                if let imageResult = self.buildImageResult(from: info, options: options) {
                    imageLock.lock()
                    images[index] = imageResult
                    imageLock.unlock()
                    
                    self.log("Successfully processed image \(index + 1)", level: "debug")
                } else {
                    let errorMsg = "Image \(index + 1): Failed to build result"
                    self.log(errorMsg, level: "error")
                    
                    imageLock.lock()
                    errors.append(errorMsg)
                    failedIndices.append(index)
                    imageLock.unlock()
                }
            }
        }
        
        group.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            
            let successfulImages = images.compactMap { $0 }
            
            self.log(
                "Processing complete. Success: \(successfulImages.count)/\(results.count)",
                level: "info"
            )
            
            if !errors.isEmpty {
                self.log("Errors: \(errors.joined(separator: ", "))", level: "warning")
            }
            
            let result = MultipleImagePickerResult(
                images: successfulImages,
                totalSelected: results.count,
                successCount: successfulImages.count,
                failedIndices: failedIndices,
                errors: errors
            )
            
            self.multipleImagePickerCompletion?(result)
            self.cleanupState()
        }
    }
}
