import XCTest
import Files
import Publish
@testable import PublishFilePipeline

final class PublishFilePipelineTests: XCTestCase {
    func testCacheBustPreservesContentAndUsesSHA256Filename() throws {
        let folder = try Folder.temporary.createSubfolder(named: UUID().uuidString)
        defer { try? folder.delete() }
        let file = try folder.createFile(named: "image.svg", contents: Data("abc".utf8))
        let input = PipelineFileWrapper(file: file, path: "images/image.svg")
        let result = try CacheBustStage().handle(input)

        XCTAssertEqual(result.canonical.string,
                       "images/image.ungWv48Bz-pBQUDeXa4iI7ADYaOWF3qctBD_YfIAFa0.svg")
        XCTAssertEqual(try result.output.first?.file.read(), Data("abc".utf8))
        XCTAssertEqual(result.source.first?.canonical, input.canonical)
    }

    static var allTests = [
        ("testCacheBustPreservesContentAndUsesSHA256Filename", testCacheBustPreservesContentAndUsesSHA256Filename),
    ]
}
