import XCTest
@testable import TestItAdapter
import AdaptersApi

class HtmlEscapeUtilsTests: XCTestCase {
    
    override func setUp() {
        super.setUp()
        // Clear environment variable before each test
        unsetenv("NO_ESCAPE_HTML")
    }
    
    override func tearDown() {
        // Clean up environment variable after each test
        unsetenv("NO_ESCAPE_HTML")
        super.tearDown()
    }
    
    // MARK: - Basic HTML Tag Escaping Tests
    
    func testEscapeHtmlTags_WithSimpleHtmlTags_ShouldEscape() {
        // Arrange
        let input = "<script>alert('xss')</script>"
        let expected = "&lt;script&gt;alert('xss')&lt;/script&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "HTML tags should be escaped")
    }
    
    func testEscapeHtmlTags_WithComplexHtmlTags_ShouldEscape() {
        // Arrange
        let input = "<div class=\"test\"><p>Hello <b>World</b></p></div>"
        let expected = "&lt;div class=\"test\"&gt;&lt;p&gt;Hello &lt;b&gt;World&lt;/b&gt;&lt;/p&gt;&lt;/div&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Complex HTML tags should be escaped")
    }
    
    func testEscapeHtmlTags_WithSelfClosingTags_ShouldEscape() {
        // Arrange
        let input = "<img src=\"test.jpg\" /><br/>"
        let expected = "&lt;img src=\"test.jpg\" /&gt;&lt;br/&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Self-closing HTML tags should be escaped")
    }
    
    func testEscapeHtmlTags_WithNoHtmlTags_ShouldReturnOriginal() {
        // Arrange
        let input = "Just a regular string with no HTML"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, input, "String without HTML tags should remain unchanged")
    }
    
    func testEscapeHtmlTags_WithMathExpressions_ShouldNotEscape() {
        // Arrange
        let input = "2 < 3 and 5 > 4"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, input, "Math expressions without HTML tags should remain unchanged")
    }
    
    func testEscapeHtmlTags_WithAlreadyEscapedContent_ShouldNotDoubleEscape() {
        // Arrange
        let input = "&lt;script&gt;alert('test')&lt;/script&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, input, "Already escaped content should not be double-escaped")
    }
    
    func testEscapeHtmlTags_WithMixedEscapedAndUnescaped_ShouldEscapeOnlyUnescaped() {
        // Arrange
        let input = "&lt;div&gt;<p>test</p>&lt;/div&gt;"
        let expected = "&lt;div&gt;&lt;p&gt;test&lt;/p&gt;&lt;/div&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should escape only unescaped tags")
    }
    
    func testEscapeHtmlTags_WithNilInput_ShouldReturnNil() {
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(nil)
        
        // Assert
        XCTAssertNil(result, "Nil input should return nil")
    }
    
    func testEscapeHtmlTags_WithEmptyString_ShouldReturnEmpty() {
        // Arrange
        let input = ""
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, "", "Empty string should remain empty")
    }
    
    // MARK: - Environment Variable Tests
    
    func testEscapeHtmlTags_WithNoEscapeEnvVar_ShouldReturnOriginal() {
        // Arrange
        setenv("NO_ESCAPE_HTML", "true", 1)
        let input = "<script>alert('xss')</script>"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, input, "Should return original when NO_ESCAPE_HTML is true")
    }
    
    func testEscapeHtmlTags_WithNoEscapeEnvVarCaseInsensitive_ShouldReturnOriginal() {
        // Arrange
        setenv("NO_ESCAPE_HTML", "TRUE", 1)
        let input = "<div>test</div>"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, input, "Should be case insensitive for TRUE")
    }
    
    func testEscapeHtmlTags_WithNoEscapeEnvVarFalse_ShouldEscape() {
        // Arrange
        setenv("NO_ESCAPE_HTML", "false", 1)
        let input = "<script>test</script>"
        let expected = "&lt;script&gt;test&lt;/script&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should escape when NO_ESCAPE_HTML is false")
    }
    
    // MARK: - String Array Tests
    
    func testEscapeHtmlInStringArray_WithHtmlTags_ShouldEscapeAll() {
        // Arrange
        let input = ["<div>test1</div>", "normal text", "<p>test2</p>"]
        let expected = ["&lt;div&gt;test1&lt;/div&gt;", "normal text", "&lt;p&gt;test2&lt;/p&gt;"]
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlInStringArray(input)
        
        // Assert
        XCTAssertEqual(result, expected, "All strings with HTML should be escaped")
    }
    
    func testEscapeHtmlInStringArray_WithNilInput_ShouldReturnNil() {
        // Act
        let result = HtmlEscapeUtils.escapeHtmlInStringArray(nil)
        
        // Assert
        XCTAssertNil(result, "Nil input should return nil")
    }
    
    func testEscapeHtmlInStringArray_WithEmptyArray_ShouldReturnEmpty() {
        // Arrange
        let input: [String] = []
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlInStringArray(input)
        
        // Assert
        XCTAssertEqual(result, [], "Empty array should remain empty")
    }
    
    func testEscapeHtmlInStringArray_WithNoEscapeEnvVar_ShouldReturnOriginal() {
        // Arrange
        setenv("NO_ESCAPE_HTML", "true", 1)
        let input = ["<div>test1</div>", "<p>test2</p>"]
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlInStringArray(input)
        
        // Assert
        XCTAssertEqual(result, input, "Should return original when NO_ESCAPE_HTML is true")
    }
    
    // MARK: - Mock API Model Tests
    
    func testHtmlEscapableProtocol_MockAutoTestModel() {
        // Arrange
        var mockModel = MockAutoTestModel(
            name: "<script>Test Name</script>",
            description: "<div>Test Description</div>",
            steps: ["<p>Step 1</p>", "Normal step", "<b>Step 3</b>"]
        )
        
        // Act
        mockModel.escapeHtmlProperties()
        
        // Assert
        XCTAssertEqual(mockModel.name, "&lt;script&gt;Test Name&lt;/script&gt;")
        XCTAssertEqual(mockModel.description, "&lt;div&gt;Test Description&lt;/div&gt;")
        XCTAssertEqual(mockModel.steps, ["&lt;p&gt;Step 1&lt;/p&gt;", "Normal step", "&lt;b&gt;Step 3&lt;/b&gt;"])
    }
    
    // MARK: - Real API Model Tests
    
    func testRealApiModel_AutoTestCreateApiModel_EscapeHtmlProperties() {
        // Arrange
        let projectId = UUID()
        var model = AutoTestCreateApiModel(
            projectId: projectId,
            externalId: "test-external-id",
            name: "<script>Test Name</script>",
            namespace: "<div>Test Namespace</div>",
            classname: "<p>Test Class</p>",
            title: "<h1>Test Title</h1>",
            description: "<div>Test <b>Description</b> with HTML</div>",
            isFlaky: false,
            externalKey: "<span>External Key</span>"
        )
        
        // Add some steps with HTML
        model.steps = [
            AutoTestStepApiModel(
                title: "<h2>Step Title</h2>",
                description: "<p>Step description</p>"
            )
        ]
        
        // Add labels with HTML
        model.labels = [
            LabelApiModel(name: "<label>Label Name</label>", globalId: 1)
        ]
        
        // Add links with HTML
        model.links = [
            LinkCreateApiModel(
                title: "<title>Link Title</title>",
                url: "https://example.com",
                description: "<desc>Link Description</desc>",
                type: LinkType.defect
            )
        ]
        
        // Act
        model.escapeHtmlProperties()
        
        // Assert
        XCTAssertEqual(model.name, "&lt;script&gt;Test Name&lt;/script&gt;")
        XCTAssertEqual(model.namespace, "&lt;div&gt;Test Namespace&lt;/div&gt;")
        XCTAssertEqual(model.classname, "&lt;p&gt;Test Class&lt;/p&gt;")
        XCTAssertEqual(model.title, "&lt;h1&gt;Test Title&lt;/h1&gt;")
        XCTAssertEqual(model.description, "&lt;div&gt;Test &lt;b&gt;Description&lt;/b&gt; with HTML&lt;/div&gt;")
        XCTAssertEqual(model.externalKey, "&lt;span&gt;External Key&lt;/span&gt;")
        
        // Check steps
        XCTAssertEqual(model.steps?[0].title, "&lt;h2&gt;Step Title&lt;/h2&gt;")
        XCTAssertEqual(model.steps?[0].description, "&lt;p&gt;Step description&lt;/p&gt;")
        
        // Check labels
        XCTAssertEqual(model.labels?[0].name, "&lt;label&gt;Label Name&lt;/label&gt;")
        
        // Check links (URL should not be escaped)
        XCTAssertEqual(model.links?[0].title, "&lt;title&gt;Link Title&lt;/title&gt;")
        XCTAssertEqual(model.links?[0].description, "&lt;desc&gt;Link Description&lt;/desc&gt;")
        XCTAssertEqual(model.links?[0].url, "https://example.com") // URL should remain unchanged
    }

    func testRealApiModel_AutoTestCreateApiModel_DoesNotEscapeExternalId() {
        let projectId = UUID()
        var model = AutoTestCreateApiModel(
            projectId: projectId,
            externalId: "<test>",
            name: "<b>Name</b>"
        )

        model.escapeHtmlProperties()

        XCTAssertEqual(model.externalId, "<test>")
        XCTAssertEqual(model.name, "&lt;b&gt;Name&lt;/b&gt;")
    }

    func testRealApiModel_AutoTestUpdateApiModel_DoesNotEscapeExternalId() {
        let projectId = UUID()
        var model = AutoTestUpdateApiModel(
            projectId: projectId,
            externalId: "<test>",
            name: "<b>Name</b>",
            resetLayer: false
        )

        model.escapeHtmlProperties()

        XCTAssertEqual(model.externalId, "<test>")
        XCTAssertEqual(model.name, "&lt;b&gt;Name&lt;/b&gt;")
    }
    
    func testRealApiModel_AutoTestResultsForTestRunModel_EscapeHtmlProperties() {
        // Arrange
        let configurationId = UUID()
        
        var model = AutoTestResultsForTestRunModel(
            configurationId: configurationId,
            autoTestExternalId: "test-external-id",
            outcome: .passed,
            message: "<div>Test message with <b>HTML</b></div>",
            traces: "<pre>Stack trace with <code>HTML</code></pre>"
        )
        
        // Add step results with HTML
        model.stepResults = [
            AttachmentPutModelAutoTestStepResultsModel(
                title: "<h3>Step Title</h3>",
                description: "<p>Step description</p>",
                info: "<info>Additional info</info>",
                outcome: .passed,
                duration: 1000,
                parameters: ["param": "<param>Parameter 1</param>", "normal": "Normal parameter"]
            )
        ]
        
        // Add setup results
        model.setupResults = [
            AttachmentPutModelAutoTestStepResultsModel(outcome: .passed, duration: 500)
        ]
        
        // Add teardown results
        model.teardownResults = [
            AttachmentPutModelAutoTestStepResultsModel(outcome: .passed, duration: 300)
        ]
        
        // Act
        model.escapeHtmlProperties()
        
        // Assert
        XCTAssertEqual(model.message, "&lt;div&gt;Test message with &lt;b&gt;HTML&lt;/b&gt;&lt;/div&gt;")
        XCTAssertEqual(model.traces, "&lt;pre&gt;Stack trace with &lt;code&gt;HTML&lt;/code&gt;&lt;/pre&gt;")
        
        // Check step results
        XCTAssertEqual(model.stepResults?[0].title, "&lt;h3&gt;Step Title&lt;/h3&gt;")
        XCTAssertEqual(model.stepResults?[0].description, "&lt;p&gt;Step description&lt;/p&gt;")
        XCTAssertEqual(model.stepResults?[0].info, "&lt;info&gt;Additional info&lt;/info&gt;")
        XCTAssertEqual(model.stepResults?[0].parameters?["param"], "&lt;param&gt;Parameter 1&lt;/param&gt;")
        XCTAssertEqual(model.stepResults?[0].parameters?["normal"], "Normal parameter")
    }

    func testRealApiModel_AutoTestResultsForTestRunModel_DoesNotEscapeAutoTestExternalId() {
        var model = AutoTestResultsForTestRunModel(
            configurationId: UUID(),
            autoTestExternalId: "<test>",
            outcome: .passed,
            message: "<b>passed</b>"
        )

        model.escapeHtmlProperties()

        XCTAssertEqual(model.autoTestExternalId, "<test>")
        XCTAssertEqual(model.message, "&lt;b&gt;passed&lt;/b&gt;")
    }
    
    func testRealApiModel_TestResultUpdateRequest_EscapeHtmlProperties() {
        // Arrange
        var model = TestResultUpdateRequest(
            comment: "<div>Test comment with <i>HTML</i> tags</div>"
        )
        
        // Add setup results (these support title/description escaping)
        model.setupResults = [
            AutoTestStepResultUpdateRequest(
                title: "<title>Step Title</title>",
                description: "<desc>Step Description</desc>",
                info: "<info>Step Info</info>",
                outcome: .passed,
                duration: 1000,
                parameters: ["param1": "<param1>Value1</param1>", "normal": "Normal value"]
            )
        ]
        
        // Act
        model.escapeHtmlProperties()
        
        // Assert
        XCTAssertEqual(model.comment, "&lt;div&gt;Test comment with &lt;i&gt;HTML&lt;/i&gt; tags&lt;/div&gt;")
        
        // Check setup results
        XCTAssertEqual(model.setupResults?[0].title, "&lt;title&gt;Step Title&lt;/title&gt;")
        XCTAssertEqual(model.setupResults?[0].description, "&lt;desc&gt;Step Description&lt;/desc&gt;")
        XCTAssertEqual(model.setupResults?[0].info, "&lt;info&gt;Step Info&lt;/info&gt;")
        XCTAssertEqual(model.setupResults?[0].parameters?["param1"], "&lt;param1&gt;Value1&lt;/param1&gt;")
        XCTAssertEqual(model.setupResults?[0].parameters?["normal"], "Normal value")
    }
    
    // MARK: - Performance Tests
    
    func testPerformanceEscapeHtmlTags_LargeString() {
        // Arrange
        let input = String(repeating: "<div>test content</div>", count: 1000)
        
        // Act & Assert
        measure {
            _ = HtmlEscapeUtils.escapeHtmlTags(input)
        }
    }
    
    func testPerformanceEscapeHtmlInStringArray_LargeArray() {
        // Arrange
        let input = Array(repeating: "<div>test content</div>", count: 1000)
        
        // Act & Assert
        measure {
            _ = HtmlEscapeUtils.escapeHtmlInStringArray(input)
        }
    }
    
    func testPerformanceRealApiModel_LargeDataSet() {
        // Arrange
        let projectId = UUID()
        var models: [AutoTestCreateApiModel] = []
        
        for i in 0..<100 {
            var model = AutoTestCreateApiModel(
                projectId: projectId,
                externalId: "test-\(i)",
                name: "<script>Test \(i)</script>",
                namespace: "<div>Namespace \(i)</div>",
                classname: "<p>Class \(i)</p>",
                title: "<h1>Title \(i)</h1>",
                description: "<div>Description \(i) with <b>HTML</b></div>"
            )
            
            model.steps = [
                AutoTestStepApiModel(
                    title: "<h2>Step \(i)</h2>",
                    description: "<p>Description \(i)</p>"
                )
            ]
            
            models.append(model)
        }
        
        // Act & Assert
        measure {
            for var model in models {
                model.escapeHtmlProperties()
            }
        }
    }
    
    // MARK: - Edge Cases
    
    func testEscapeHtmlTags_WithSpecialCharacters() {
        // Arrange
        let input = "<div>Test with special chars: ñáéíóú & symbols!</div>"
        let expected = "&lt;div&gt;Test with special chars: ñáéíóú & symbols!&lt;/div&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should handle special characters correctly")
    }
    
    func testEscapeHtmlTags_WithNestedQuotes() {
        // Arrange
        let input = "<div class=\"container 'inner'\">Content</div>"
        let expected = "&lt;div class=\"container 'inner'\"&gt;Content&lt;/div&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should handle nested quotes correctly")
    }
    
    func testEscapeHtmlTags_WithMalformedHtml() {
        // Arrange
        let input = "<div><p>Unclosed tag and <script malformed"
        let expected = "&lt;div&gt;&lt;p&gt;Unclosed tag and <script malformed"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should handle malformed HTML correctly")
    }
    
    func testEscapeHtmlTags_WithXmlTags() {
        // Arrange
        let input = "<?xml version=\"1.0\"?><root><item>test</item></root>"
        let expected = "<?xml version=\"1.0\"?>&lt;root&gt;&lt;item&gt;test&lt;/item&gt;&lt;/root&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should escape XML tags as well")
    }
    
    func testEscapeHtmlTags_WithComments() {
        // Arrange
        let input = "<!-- This is a comment --><div>content</div>"
        let expected = "<!-- This is a comment -->&lt;div&gt;content&lt;/div&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should preserve comments and escape HTML tags")
    }
    
    func testEscapeHtmlTags_WithUnicodeCharacters() {
        // Arrange
        let input = "<div>Unicode: 🚀 💻 ⚡ テスト</div>"
        let expected = "&lt;div&gt;Unicode: 🚀 💻 ⚡ テスト&lt;/div&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should handle Unicode characters correctly")
    }
    
    func testEscapeHtmlTags_WithNewlinesAndTabs() {
        // Arrange
        let input = "<div>\n\tContent with\n\ttabs and newlines\n</div>"
        let expected = "&lt;div&gt;\n\tContent with\n\ttabs and newlines\n&lt;/div&gt;"
        
        // Act
        let result = HtmlEscapeUtils.escapeHtmlTags(input)
        
        // Assert
        XCTAssertEqual(result, expected, "Should handle newlines and tabs correctly")
    }
    
    // MARK: - Regex Pattern Tests
    
    func testHtmlDetectionRegex_VariousFormats() {
        let testCases = [
            ("<div>", true),
            ("<div/>", true),
            ("<div />", true),
            ("<div class=\"test\">", true),
            ("<a title=\"first > value\" data-label='second > value'>", true),
            ("<a title=\"unterminated >", false),
            ("<5>", false),
            ("< div>", false), // Space after < should not match
            ("<>", false), // Empty tag should not match
            ("<<div>", true), // Should match the valid part
            ("text < div", false), // No valid HTML tag
            ("<script>", true),
            ("</script>", true),
            ("<!-- comment -->", false)
        ]
        
        for (input, shouldMatch) in testCases {
            let result = HtmlEscapeUtils.escapeHtmlTags(input)
            
            if shouldMatch {
                XCTAssertNotEqual(result, input, "'\(input)' should be detected as containing HTML and escaped")
            } else {
                XCTAssertEqual(result, input, "'\(input)' should NOT be detected as containing HTML")
            }
        }
    }

    func testEscapeHtmlTags_PreservesSurroundingTextAndTracebackTokens() {
        let input = "in <module>: value < 10 and <b>bold</b> and value > 1"
        let expected = "in <module>: value < 10 and &lt;b&gt;bold&lt;/b&gt; and value > 1"

        XCTAssertEqual(HtmlEscapeUtils.escapeHtmlTags(input), expected)
    }
    
    // MARK: - Thread Safety Tests
    
    func testThreadSafety_ConcurrentEscaping() {
        let expectation = XCTestExpectation(description: "Concurrent escaping should be thread-safe")
        expectation.expectedFulfillmentCount = 10
        
        let queue = DispatchQueue.global(qos: .userInitiated)
        let group = DispatchGroup()
        
        for i in 0..<10 {
            group.enter()
            queue.async {
                let input = "<div>Test \(i) with <script>HTML</script></div>"
                let expected = "&lt;div&gt;Test \(i) with &lt;script&gt;HTML&lt;/script&gt;&lt;/div&gt;"
                
                let result = HtmlEscapeUtils.escapeHtmlTags(input)
                XCTAssertEqual(result, expected, "Thread \(i) should escape correctly")
                
                expectation.fulfill()
                group.leave()
            }
        }
        
        group.wait()
        wait(for: [expectation], timeout: 5.0)
    }
}

// MARK: - Mock Models for Testing

struct MockAutoTestModel: HtmlEscapable {
    var name: String
    var description: String?
    var steps: [String]
    
    mutating func escapeHtmlProperties() {
        self.name = HtmlEscapeUtils.escapeHtmlTags(self.name) ?? self.name
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        self.steps = HtmlEscapeUtils.escapeHtmlInStringArray(self.steps) ?? self.steps
    }
}

struct MockStepModel: HtmlEscapable {
    var title: String?
    var description: String?
    var expected: String?
    
    mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        self.expected = HtmlEscapeUtils.escapeHtmlTags(self.expected)
    }
}

// MARK: - Integration Tests

extension HtmlEscapeUtilsTests {
    
    func testIntegration_CompleteWorkflow() {
        // Arrange - Simulate real-world API model data
        var mockModel = MockAutoTestModel(
            name: "<script>alert('XSS')</script> Test Case",
            description: "<div>This is a <b>test</b> description with <i>HTML</i> tags</div>",
            steps: [
                "<p>First step with HTML</p>",
                "Normal step without HTML",
                "<ul><li>List item 1</li><li>List item 2</li></ul>"
            ]
        )
        
        // Act
        mockModel.escapeHtmlProperties()
        
        // Assert
        XCTAssertEqual(
            mockModel.name,
            "&lt;script&gt;alert('XSS')&lt;/script&gt; Test Case",
            "Name should be properly escaped"
        )
        
        XCTAssertEqual(
            mockModel.description,
            "&lt;div&gt;This is a &lt;b&gt;test&lt;/b&gt; description with &lt;i&gt;HTML&lt;/i&gt; tags&lt;/div&gt;",
            "Description should be properly escaped"
        )
        
        let expectedSteps = [
            "&lt;p&gt;First step with HTML&lt;/p&gt;",
            "Normal step without HTML",
            "&lt;ul&gt;&lt;li&gt;List item 1&lt;/li&gt;&lt;li&gt;List item 2&lt;/li&gt;&lt;/ul&gt;"
        ]
        XCTAssertEqual(mockModel.steps, expectedSteps, "All steps should be properly escaped")
    }
    
    func testIntegration_WithEnvironmentVariableDisabled() {
        // Arrange
        setenv("NO_ESCAPE_HTML", "true", 1)
        
        var mockModel = MockAutoTestModel(
            name: "<script>Test</script>",
            description: "<div>Description</div>",
            steps: ["<p>Step</p>"]
        )
        
        let originalModel = mockModel
        
        // Act
        mockModel.escapeHtmlProperties()
        
        // Assert - Should remain unchanged
        XCTAssertEqual(mockModel.name, originalModel.name)
        XCTAssertEqual(mockModel.description, originalModel.description)
        XCTAssertEqual(mockModel.steps, originalModel.steps)
    }
    
    func testIntegration_RealApiWorkflow() {
        // Arrange - Test the complete workflow with real API models
        let projectId = UUID()
        var autoTestModel = AutoTestCreateApiModel(
            projectId: projectId,
            externalId: "integration-test",
            name: "<script>Integration Test</script>",
            description: "<div>Integration test with <b>HTML</b></div>"
        )
        
        var resultModel = AutoTestResultsForTestRunModel(
            configurationId: UUID(),
            autoTestExternalId: "integration-test",
            outcome: .passed,
            message: "<p>Test passed with <em>success</em></p>",
            traces: "<pre>No errors</pre>"
        )
        
        var updateModel = TestResultUpdateRequest(
            comment: "<div>Updated comment with <strong>HTML</strong></div>"
        )
        
        // Act
        autoTestModel.escapeHtmlProperties()
        resultModel.escapeHtmlProperties()
        updateModel.escapeHtmlProperties()
        
        // Assert
        XCTAssertEqual(autoTestModel.name, "&lt;script&gt;Integration Test&lt;/script&gt;")
        XCTAssertEqual(autoTestModel.description, "&lt;div&gt;Integration test with &lt;b&gt;HTML&lt;/b&gt;&lt;/div&gt;")
        
        XCTAssertEqual(resultModel.message, "&lt;p&gt;Test passed with &lt;em&gt;success&lt;/em&gt;&lt;/p&gt;")
        XCTAssertEqual(resultModel.traces, "&lt;pre&gt;No errors&lt;/pre&gt;")
        
        XCTAssertEqual(updateModel.comment, "&lt;div&gt;Updated comment with &lt;strong&gt;HTML&lt;/strong&gt;&lt;/div&gt;")
    }
} 