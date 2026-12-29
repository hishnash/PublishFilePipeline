//
//  ImageAsWEBPStage.swift
//  PublishFilePipeline
//
//  Created by Matthaus Woolard on 10/10/2024.
//

import Foundation
import Crypto
import Files

#if canImport(AppKit)

import CoreGraphics
import CoreImage
import UniformTypeIdentifiers
import ImageIO
import JxlCoder
import AppKit

public struct ImageAsJEPGXLStage: SingleFilePipelineStage {
    enum ImageConvertError: Error {
        case failedToLoadImage
        case failedToSaveImage
    }
        
    let quality: Int
    
    public init(quality: Int) {
        self.quality = quality
    }
    
    public func run(
        input: any PipelineFile,
        on context: PipelineContext
    ) throws -> any PipelineFile {
        let fileData = try input.output.file.read()
        
        guard let nsImage = NSImage(data: fileData) else {
            throw ImageConvertError.failedToLoadImage
        }
        
        let newName = "\(input.canonical.nameExcludingExtension).converted.jxl"
        let file = try PipelineTemporaryStageFile(from: input, emptyNamed: newName)
    
        let imageData = try JXLCoder.encode(
            image: nsImage,
            colorSpace: nsImage.hasAlphaChannel ? .rgba : .rgb,
            effort: Self.effort,
            quality: quality,
            decodingSpeed: .medium
        )
        
        try file.file.file.write(imageData)
        return file
    }
}

extension NSImage {
    var hasAlphaChannel: Bool {
        guard let cgImage = self.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return false
        }
        return !CIImage(cgImage: cgImage).isOpaque
    }
}

#else
public struct ImageAsJEPGXLStage: SingleFilePipelineStage {
    let quality: Int
    
    public init(quality: Int) {
        self.quality = quality
    }
    
    public func run(
        input: any PipelineFile,
        on context: PipelineContext
    ) throws -> any PipelineFile {
        throw FilePipelineErrors.notImplemented
    }
}
#endif

extension ImageAsJEPGXLStage {
    /// Higher efforts are much slower, and with the current encoder give no better size or quality.
    static let effort = 7
}

public extension ImageAsJEPGXLStage {
    var tags: [String] {
        // Part of the cache key, so changing the effort re-encodes existing images.
        ["asJPEGXL@\(quality)-effort\(Self.effort)"]
    }
}
