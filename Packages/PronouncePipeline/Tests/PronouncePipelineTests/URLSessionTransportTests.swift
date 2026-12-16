import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the requests the real transport sends (REQ-SRC-4, D-154, R2-37).
internal struct URLSessionTransportTests {
    @Test
    internal func `D-154 every request asks for gzip and carries the User-Agent`() throws {
        // R2-37: the crawler asks for gzip, as Wikimedia's API etiquette asks.
        let url = try #require(URL(string: "https://en.wikipedia.org/w/api.php?action=query"))
        let request = URLSessionTransport.request(for: url, userAgent: PipelineConstants.userAgent)
        #expect(request.value(forHTTPHeaderField: "Accept-Encoding") == "gzip")
        #expect(request.value(forHTTPHeaderField: "User-Agent") == PipelineConstants.userAgent)
        #expect(request.httpMethod == "GET")
        #expect(request.url == url)
    }
}
