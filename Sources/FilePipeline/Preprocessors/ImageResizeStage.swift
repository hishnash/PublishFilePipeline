//
//  ImageResizeStage.swift
//
//
//  Created by Matthaus Woolard on 18/06/2024.
//

import Foundation
import Crypto
import Files

#if canImport(CoreImage)

import CoreGraphics
import CoreImage

public struct ImageResizeStage: SingleFilePipelineStage {
    
    
    let targetWidthInPoints: Int
    let scale: Scale
    
    public init(targetWidthInPoints: Int, scale: Scale) {
        self.targetWidthInPoints = targetWidthInPoints
        self.scale = scale
    }
    
    /**
     
     Resize the image contained within the input file.
     
     It should be resized to be the width in Points based on the scale selected.
     
     If the file is not large enough to meet this scale it through throw an error.
     
     Should be able to handle PNG, JEPG etc, should output JEPG
     */
    public func run(
        input: any PipelineFile,
        on context: PipelineContext
    ) throws -> any PipelineFile {
        let fileData = try input.output.file.read()
        // Compute target width
        let targetWidth = targetWidthInPoints * scale.rawValue
        // load image from fileData
        guard let image = CIImage(data: fileData) else {
            throw ImageResizeError.failedToLoadImage
        }
        
        guard Int(image.extent.width) >= targetWidth else {
            throw ImageResizeError.imageToSmall
        }
        
        let scaleFactor = CGFloat(targetWidth) / image.extent.width
        // The scaled height is rarely a whole number. Rendering it as is adds a partly covered row, seen as
        // a dark or transparent line. Extend the edge pixels, then crop to whole pixels instead.
        let targetSize = CGSize(
            width: CGFloat(targetWidth),
            height: max(1, (image.extent.height * scaleFactor).rounded())
        )
        let scaledImage = image
            .clampedToExtent()
            .transformed(by: .init(scaleX: scaleFactor, y: scaleFactor), highQualityDownsample: true)
            .cropped(to: CGRect(origin: .zero, size: targetSize))
        let newName = "\(input.canonical.nameExcludingExtension)-w\(self.targetWidthInPoints)pt@\(scale.rawValue)x.png"
        let file = try PipelineTemporaryStageFile(from: input, emptyNamed: newName)
        let context = CIContext()
 
        let format: CIFormat = image.isOpaque ? .rgbXf: .RGBAf
        
        guard let imageData = context.pngRepresentation(
            of: scaledImage,
            format: format,
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!) else {
            throw ImageResizeError.failedToSaveImage
        }
        try file.file.file.write(imageData)
        return file
    }
}
#else
public struct ImageResizeStage: SingleFilePipelineStage {
    let targetWidthInPoints: Int
    let scale: Scale
    
    public init(targetWidthInPoints: Int, scale: Scale) {
        self.targetWidthInPoints = targetWidthInPoints
        self.scale = scale
    }
    
    public func run(
        input: any PipelineFile,
        on context: PipelineContext
    ) throws -> any PipelineFile {
        throw FilePipelineErrors.notImplemented
    }
}
#endif


public extension ImageResizeStage {
    enum Scale: Int, Codable {
        case one = 1
        case two = 2
        case three = 3
    }
    
    enum ImageResizeError: Error {
        case failedToLoadImage
        case failedToSaveImage
        case imageToSmall
    }
    
    var tags: [String] {
        // Part of the cache key: change the suffix when the resized output changes.
        ["ImageResizePreprocessor-\(targetWidthInPoints)@\(scale.rawValue)-wholePixels"]
    }
}
