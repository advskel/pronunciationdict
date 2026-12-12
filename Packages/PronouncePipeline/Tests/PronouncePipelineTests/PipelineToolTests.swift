import Testing

@testable import PronouncePipeline

/// Tests of the tool's entry point.
///
/// Add real suites, one file for each source file, named
/// `<Subject>Tests.swift`, alongside the code they cover.
internal struct PipelineToolTests {
    @Test
    @MainActor
    internal func `REQ-DEV-6 the entry point runs and names the pipeline's spec`() {
        PipelineTool.main()
        #expect(PipelineTool.notice.contains("docs/spec/05-pipeline.md"))
    }
}
