#if canImport(SwiftUI)
    import CoreGraphics
    import Foundation
    import ImageIO
    import UniformTypeIdentifiers

    /// The raw pixels of one rendered frame.
    ///
    /// Pixels are 8-bit sRGB with premultiplied alpha, four bytes per pixel in red, green, blue,
    /// alpha order, row by row from the top-left corner with no padding. Every renderer in this
    /// product produces this layout, so frames from ``HostedView``, ``ViewRendering``, and
    /// decoded image files compare directly. Two frames are equal when their pixel sizes and
    /// every byte match.
    ///
    /// Comparing frames costs one pass over memory. Encoding costs far more, so call
    /// ``pngData()`` only for a frame that is written to disk or attached to a test.
    ///
    /// ## Topics
    ///
    /// ### Creating a frame
    /// - ``init(imageData:)``
    /// - ``init(pixelData:pixelWidth:pixelHeight:)``
    ///
    /// ### Reading pixels
    /// - ``pixelWidth``
    /// - ``pixelHeight``
    /// - ``pixelSize``
    /// - ``pixelData``
    ///
    /// ### Encoding
    /// - ``pngData()``
    public struct RenderedFrame: Sendable, Equatable {
        static let bytesPerPixel = 4
        static let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        // The named sRGB space always exists; the fallback only keeps this non-optional.
        static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

        /// The number of pixel columns.
        public let pixelWidth: Int
        /// The number of pixel rows.
        public let pixelHeight: Int
        /// The pixel bytes: `pixelWidth * pixelHeight * 4` of them, in the layout this type describes.
        public private(set) var pixelData: Data

        /// The width and height in pixels.
        public var pixelSize: CGSize { CGSize(width: pixelWidth, height: pixelHeight) }

        /// Creates a frame from pixel bytes that already use this type's layout.
        /// - Parameters:
        ///   - pixelData: Premultiplied sRGB RGBA bytes, row by row from the top-left corner.
        ///   - pixelWidth: The number of pixel columns.
        ///   - pixelHeight: The number of pixel rows.
        /// - Precondition: Both dimensions are positive and `pixelData` holds exactly
        ///   `pixelWidth * pixelHeight * 4` bytes.
        public init(pixelData: Data, pixelWidth: Int, pixelHeight: Int) {
            precondition(pixelWidth > 0 && pixelHeight > 0, "Pixel dimensions must be positive")
            precondition(
                pixelData.count == pixelWidth * pixelHeight * Self.bytesPerPixel,
                "Pixel data must hold four bytes per pixel")
            self.pixelWidth = pixelWidth
            self.pixelHeight = pixelHeight
            self.pixelData = pixelData
        }

        /// Decodes an encoded image into pixels.
        ///
        /// The image is drawn into an sRGB buffer, so different encodings and color profiles of
        /// the same picture decode to the same frame.
        /// - Parameter imageData: PNG or other ImageIO-readable bytes.
        /// - Throws: ``RenderingError/decodingFailed`` when the bytes are not a readable image.
        public init(imageData: Data) throws(RenderingError) {
            var storage: RenderedFrame?
            guard let image = Self.decodedImage(imageData), Self.draw(image, into: &storage), let storage else {
                throw .decodingFailed
            }
            self = storage
        }

        /// Reads the first image in encoded bytes; ImageIO defers decompression until it is drawn.
        static func decodedImage(_ imageData: Data) -> CGImage? {
            CGImageSourceCreateWithData(imageData as CFData, nil).flatMap {
                CGImageSourceCreateImageAtIndex($0, 0, nil)
            }
        }

        /// Encodes the pixels as a PNG tagged with the sRGB color profile.
        ///
        /// Opaque pixels survive a round trip through ``init(imageData:)`` exactly. PNG stores
        /// straight alpha, so translucent pixels can come back one step away per channel.
        /// - Returns: PNG bytes.
        /// - Throws: ``RenderingError/encodingFailed`` when ImageIO cannot write the image.
        public func pngData() throws(RenderingError) -> Data {
            try encoded(as: UTType.png.identifier)
        }

        /// Encodes the pixels as the image type with the given uniform type identifier.
        func encoded(as typeIdentifier: String) throws(RenderingError) -> Data {
            let data = NSMutableData()
            guard let image = cgImage(),
                let destination = CGImageDestinationCreateWithData(data, typeIdentifier as CFString, 1, nil),
                Self.write(image, to: destination)
            else {
                throw .encodingFailed
            }
            return data as Data
        }

        /// Wraps the pixels in an image without copying them.
        func cgImage() -> CGImage? {
            CGDataProvider(data: pixelData as CFData).flatMap { provider in
                CGImage(
                    width: pixelWidth, height: pixelHeight, bitsPerComponent: 8,
                    bitsPerPixel: 8 * Self.bytesPerPixel, bytesPerRow: pixelWidth * Self.bytesPerPixel,
                    space: Self.colorSpace, bitmapInfo: Self.bitmapInfo, provider: provider, decode: nil,
                    shouldInterpolate: false, intent: .defaultIntent)
            }
        }

        /// Draws an image, converted to sRGB, into `storage` at the image's own pixel size.
        /// - Returns: Whether a bitmap could be created for the image.
        static func draw(_ image: CGImage, into storage: inout RenderedFrame?) -> Bool {
            fill(&storage, pixelWidth: image.width, pixelHeight: image.height) { buffer in
                let context = bitmapContext(buffer, pixelWidth: image.width, pixelHeight: image.height)
                context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                return context != nil
            }
        }

        /// Hands `body` a zeroed pixel buffer of the given size to draw into.
        ///
        /// `storage` keeps its allocation when it already has that size, so a caller that samples
        /// repeatedly does not allocate per sample. Zeroing first matters: renderers composite
        /// onto the buffer, so pixels a view leaves transparent would otherwise keep old content.
        /// - Returns: What `body` returned. On false, `storage` holds no meaningful pixels.
        static func fill(
            _ storage: inout RenderedFrame?, pixelWidth: Int, pixelHeight: Int,
            _ body: (UnsafeMutableRawBufferPointer) -> Bool
        ) -> Bool {
            let count = pixelWidth * pixelHeight * bytesPerPixel
            if var frame = storage.take(), frame.pixelWidth == pixelWidth, frame.pixelHeight == pixelHeight {
                frame.pixelData.resetBytes(in: 0..<count)
                storage = frame
            } else {
                storage = RenderedFrame(
                    pixelData: Data(count: count), pixelWidth: pixelWidth, pixelHeight: pixelHeight)
            }
            return storage?.pixelData.withUnsafeMutableBytes(body) ?? false
        }

        /// A bitmap context that draws into `buffer` using this type's pixel layout.
        static func bitmapContext(
            _ buffer: UnsafeMutableRawBufferPointer, pixelWidth: Int, pixelHeight: Int
        ) -> CGContext? {
            CGContext(
                data: buffer.baseAddress, width: pixelWidth, height: pixelHeight, bitsPerComponent: 8,
                bytesPerRow: pixelWidth * bytesPerPixel, space: colorSpace, bitmapInfo: bitmapInfo.rawValue)
        }

        private static func write(_ image: CGImage, to destination: CGImageDestination) -> Bool {
            CGImageDestinationAddImage(destination, image, nil)
            return CGImageDestinationFinalize(destination)
        }
    }
#endif
