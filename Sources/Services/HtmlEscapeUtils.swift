import Foundation

/// HTML escape utility for preventing XSS attacks
/// Escapes HTML tags in strings and objects
public class HtmlEscapeUtils {
    
    private static let NO_ESCAPE_HTML_ENV_VAR = "NO_ESCAPE_HTML"
    
    // Regex pattern to detect HTML tags
    private static let htmlTagPattern = try! NSRegularExpression(
        pattern: "</?(?!(?:module|lambda|listcomp|genexpr|setcomp|dictcomp|stdin|string)\\b)[a-zA-Z][a-zA-Z0-9:_-]*(?:\\s+[a-zA-Z_:][-a-zA-Z0-9_:.]*(?:\\s*=\\s*(?:\"[^\"]*\"|'[^']*'|[^\\s>]+))?)*\\s*/?>",
        options: .caseInsensitive
    )
    
    /// Escapes HTML tags to prevent XSS attacks.
    /// First checks if the string contains HTML tags using regex pattern.
    /// Only performs escaping if HTML tags are detected.
    /// Escapes matched HTML tags while preserving surrounding text.
    /// - Parameter text: The text to escape
    /// - Returns: Escaped text or original text if escaping is disabled or no HTML tags found
    public static func escapeHtmlTags(_ text: String?) -> String? {
        guard let text = text else { return nil }
        
        // Check if escaping is disabled via environment variable
        if let noEscapeHtml = ProcessInfo.processInfo.environment[NO_ESCAPE_HTML_ENV_VAR],
           noEscapeHtml.lowercased() == "true" {
            return text
        }
        
        let range = NSRange(location: 0, length: text.utf16.count)
        let matches = htmlTagPattern.matches(in: text, options: [], range: range)
        guard !matches.isEmpty else { return text }

        let result = NSMutableString(string: text)
        for match in matches.reversed() {
            let tag = result.substring(with: match.range)
            let escapedTag = tag.replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
            result.replaceCharacters(in: match.range, with: escapedTag)
        }
        return result as String
    }
    
    /// Escapes HTML tags in string arrays
    /// - Parameter array: Array of strings to process
    /// - Returns: Array with escaped strings
    public static func escapeHtmlInStringArray(_ array: [String]?) -> [String]? {
        guard let array = array else { return nil }
        
        // Check if escaping is disabled via environment variable
        if let noEscapeHtml = ProcessInfo.processInfo.environment[NO_ESCAPE_HTML_ENV_VAR],
           noEscapeHtml.lowercased() == "true" {
            return array
        }
        
        return array.map { escapeHtmlTags($0) ?? $0 }
    }
}

/// Protocol for objects that support HTML escaping
/// Objects implementing this protocol can have their string properties escaped
public protocol HtmlEscapable {
    mutating func escapeHtmlProperties()
}

// MARK: - API Model Extensions

import AdaptersApi

// Extend API models to support HTML escaping
extension AutoTestUpdateApiModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        // Preserve externalId as-is: HTML escaping turns "<test>" into "&lt;test&gt;" and creates duplicate autotests.
        let originalExternalId = self.externalId
        self.name = HtmlEscapeUtils.escapeHtmlTags(self.name) ?? self.name
        self.namespace = HtmlEscapeUtils.escapeHtmlTags(self.namespace)
        self.classname = HtmlEscapeUtils.escapeHtmlTags(self.classname)
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        self.externalKey = HtmlEscapeUtils.escapeHtmlTags(self.externalKey)
        
        // Handle steps array
        if var stepsArray = self.steps {
            for i in 0..<stepsArray.count {
                stepsArray[i].escapeHtmlProperties()
            }
            self.steps = stepsArray
        }
        
        // Handle setup array
        if var setupArray = self.setup {
            for i in 0..<setupArray.count {
                setupArray[i].escapeHtmlProperties()
            }
            self.setup = setupArray
        }
        
        // Handle teardown array
        if var teardownArray = self.teardown {
            for i in 0..<teardownArray.count {
                teardownArray[i].escapeHtmlProperties()
            }
            self.teardown = teardownArray
        }
        
        // Handle labels array
        if var labelsArray = self.labels {
            for i in 0..<labelsArray.count {
                labelsArray[i].escapeHtmlProperties()
            }
            self.labels = labelsArray
        }
        
        // Handle links array
        if var linksArray = self.links {
            for i in 0..<linksArray.count {
                linksArray[i].escapeHtmlProperties()
            }
            self.links = linksArray
        }
        // Restore after escapeHtmlProperties(); only descriptive fields should be escaped.
        self.externalId = originalExternalId
    }
}

extension AutoTestCreateApiModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        // Preserve externalId as-is: HTML escaping turns "<test>" into "&lt;test&gt;" and creates duplicate autotests.
        let originalExternalId = self.externalId
        self.name = HtmlEscapeUtils.escapeHtmlTags(self.name) ?? self.name
        self.namespace = HtmlEscapeUtils.escapeHtmlTags(self.namespace)
        self.classname = HtmlEscapeUtils.escapeHtmlTags(self.classname)
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        self.externalKey = HtmlEscapeUtils.escapeHtmlTags(self.externalKey)
        
        // Handle steps array
        if var stepsArray = self.steps {
            for i in 0..<stepsArray.count {
                stepsArray[i].escapeHtmlProperties()
            }
            self.steps = stepsArray
        }
        
        // Handle setup array
        if var setupArray = self.setup {
            for i in 0..<setupArray.count {
                setupArray[i].escapeHtmlProperties()
            }
            self.setup = setupArray
        }
        
        // Handle teardown array
        if var teardownArray = self.teardown {
            for i in 0..<teardownArray.count {
                teardownArray[i].escapeHtmlProperties()
            }
            self.teardown = teardownArray
        }
        
        // Handle labels array
        if var labelsArray = self.labels {
            for i in 0..<labelsArray.count {
                labelsArray[i].escapeHtmlProperties()
            }
            self.labels = labelsArray
        }
        
        // Handle links array
        if var linksArray = self.links {
            for i in 0..<linksArray.count {
                linksArray[i].escapeHtmlProperties()
            }
            self.links = linksArray
        }
        // Restore after escapeHtmlProperties(); only descriptive fields should be escaped.
        self.externalId = originalExternalId
    }
}

extension AutoTestStepApiModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title) ?? ""
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        if (steps != nil) {
            for i in 0..<steps!.count {
                steps![i].escapeHtmlProperties()
            }
        }
    }
}

extension LabelApiModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.name = HtmlEscapeUtils.escapeHtmlTags(self.name) ?? self.name
    }
}

extension LinkCreateApiModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        // URL field should not be escaped as it might break the URL
        // self.url = HtmlEscapeUtils.escapeHtmlTags(self.url)
    }
}

extension LinkPostModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        // URL field should not be escaped as it might break the URL
        // self.url = HtmlEscapeUtils.escapeHtmlTags(self.url)
    }
}

extension LinkUpdateApiModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        // URL field should not be escaped as it might break the URL
        // self.url = HtmlEscapeUtils.escapeHtmlTags(self.url)
    }
}

extension LinkPutModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        // URL field should not be escaped as it might break the URL
        // self.url = HtmlEscapeUtils.escapeHtmlTags(self.url)
    }
}

extension AutoTestResultsForTestRunModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        // Preserve autoTestExternalId as-is: must match the autotest externalId in TMS exactly.
        let originalAutoTestExternalId = self.autoTestExternalId
        self.message = HtmlEscapeUtils.escapeHtmlTags(self.message)
        self.traces = HtmlEscapeUtils.escapeHtmlTags(self.traces)
        
        // Handle setup results
        if var setupResults = self.setupResults {
            for i in 0..<setupResults.count {
                setupResults[i].escapeHtmlProperties()
            }
            self.setupResults = setupResults
        }
        
        // Handle teardown results
        if var teardownResults = self.teardownResults {
            for i in 0..<teardownResults.count {
                teardownResults[i].escapeHtmlProperties()
            }
            self.teardownResults = teardownResults
        }
        
        // Handle step results
        if var stepResults = self.stepResults {
            for i in 0..<stepResults.count {
                stepResults[i].escapeHtmlProperties()
            }
            self.stepResults = stepResults
        }
        
        // Handle links
        if var links = self.links {
            for i in 0..<links.count {
                links[i].escapeHtmlProperties()
            }
            self.links = links
        }
        // Restore after escapeHtmlProperties(); must match autotest externalId in TMS.
        self.autoTestExternalId = originalAutoTestExternalId
    }
}

extension StepResult: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.name = HtmlEscapeUtils.escapeHtmlTags(self.name)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
    }
}

extension AttachmentPutModelAutoTestStepResultsModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        
        // Handle step results array
        if var stepResultsArray = self.stepResults {
            for i in 0..<stepResultsArray.count {
                stepResultsArray[i].escapeHtmlProperties()
            }
            self.stepResults = stepResultsArray
        }
        
        // Handle parameters if they exist - escape dictionary values
        if let parameters = self.parameters {
            var escapedParameters: [String: String] = [:]
            for (key, value) in parameters {
                escapedParameters[key] = HtmlEscapeUtils.escapeHtmlTags(value) ?? value
            }
            self.parameters = escapedParameters
        }
    }
}

extension AutoTestStepResultUpdateRequest: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.title = HtmlEscapeUtils.escapeHtmlTags(self.title)
        self.description = HtmlEscapeUtils.escapeHtmlTags(self.description)
        
        // Handle step results array
        if var stepResultsArray = self.stepResults {
            for i in 0..<stepResultsArray.count {
                stepResultsArray[i].escapeHtmlProperties()
            }
            self.stepResults = stepResultsArray
        }
        
        // Handle parameters if they exist - escape dictionary values
        if let parameters = self.parameters {
            var escapedParameters: [String: String] = [:]
            for (key, value) in parameters {
                escapedParameters[key] = HtmlEscapeUtils.escapeHtmlTags(value) ?? value
            }
            self.parameters = escapedParameters
        }
    }
}

extension StepResultApiModel: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.outcome = HtmlEscapeUtils.escapeHtmlTags(self.outcome) ?? ""
    }
}

extension FixtureResult: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        // Escape string properties in FixtureResult if any exist
        // This depends on the actual structure of FixtureResult
    }
}

extension TestResultUpdateRequest: HtmlEscapable {
    public mutating func escapeHtmlProperties() {
        self.comment = HtmlEscapeUtils.escapeHtmlTags(self.comment)
        
        // Handle step results
        if var stepResults = self.stepResults {
            for i in 0..<stepResults.count {
                stepResults[i].escapeHtmlProperties()
            }
            self.stepResults = stepResults
        }
        
        // Handle setup results
        if var setupResults = self.setupResults {
            for i in 0..<setupResults.count {
                setupResults[i].escapeHtmlProperties()
            }
            self.setupResults = setupResults
        }
        
        // Handle teardown results
        if var teardownResults = self.teardownResults {
            for i in 0..<teardownResults.count {
                teardownResults[i].escapeHtmlProperties()
            }
            self.teardownResults = teardownResults
        }
    }
} 
