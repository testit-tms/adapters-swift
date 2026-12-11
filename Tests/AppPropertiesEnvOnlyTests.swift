import XCTest
@testable import testit_adapters_swift

final class AppPropertiesEnvOnlyTests: XCTestCase {

    private let managedKeys = [
        "TMS_URL",
        "TMS_PRIVATE_TOKEN",
        "TMS_PROJECT_ID",
        "TMS_CONFIGURATION_ID",
        "TMS_ADAPTER_MODE",
        "TMS_TEST_RUN_ID",
        "TMS_TEST_IT",
    ]

    private var previousEnv: [String: String?] = [:]

    override func setUp() {
        super.setUp()
        AppProperties.resetForTests()
        previousEnv = [:]
        for key in managedKeys {
            previousEnv[key] = getenv(key).flatMap { String(validatingUTF8: $0) }
            unsetenv(key)
        }
    }

    override func tearDown() {
        for key in managedKeys {
            unsetenv(key)
            if let previous = previousEnv[key], let value = previous {
                setenv(key, value, 1)
            }
        }
        AppProperties.resetForTests()
        super.tearDown()
    }

    func testInitializeEmptyIfNeeded_AllowsEnvOnlyBootstrap() {
        XCTAssertNil(AppProperties.configuration)
        AppProperties.initializeEmptyIfNeeded()
        XCTAssertEqual(AppProperties.configuration, [:])
        // Second call must not overwrite
        AppProperties.initializeEmptyIfNeeded()
        XCTAssertEqual(AppProperties.configuration, [:])
    }

    func testLoadProperties_ReadsMappedEnvironmentVariablesWithoutFile() {
        let projectId = UUID().uuidString
        let configurationId = UUID().uuidString

        setenv("TMS_URL", "https://example.testit.software", 1)
        setenv("TMS_PRIVATE_TOKEN", "secret-token", 1)
        setenv("TMS_PROJECT_ID", projectId, 1)
        setenv("TMS_CONFIGURATION_ID", configurationId, 1)
        setenv("TMS_ADAPTER_MODE", "2", 1)

        XCTAssertTrue(AppProperties.hasEnvironmentOverrides())

        let properties = AppProperties.loadProperties()

        XCTAssertEqual(properties[AppProperties.URL], "https://example.testit.software")
        XCTAssertEqual(properties[AppProperties.PRIVATE_TOKEN], "secret-token")
        XCTAssertEqual(properties[AppProperties.PROJECT_ID], projectId)
        XCTAssertEqual(properties[AppProperties.CONFIGURATION_ID], configurationId)
        XCTAssertEqual(properties[AppProperties.ADAPTER_MODE], "2")
    }

    func testEnvOverridesFileValues() {
        let fileProject = UUID().uuidString
        let envProject = UUID().uuidString
        let configurationId = UUID().uuidString

        AppProperties.initialize(propertiesString: """
        url=https://from-file.testit.software
        privateToken=file-token
        projectId=\(fileProject)
        configurationId=\(configurationId)
        adapterMode=2
        """)

        setenv("TMS_URL", "https://from-env.testit.software", 1)
        setenv("TMS_PRIVATE_TOKEN", "env-token", 1)
        setenv("TMS_PROJECT_ID", envProject, 1)

        let properties = AppProperties.loadProperties()

        XCTAssertEqual(properties[AppProperties.URL], "https://from-env.testit.software")
        XCTAssertEqual(properties[AppProperties.PRIVATE_TOKEN], "env-token")
        XCTAssertEqual(properties[AppProperties.PROJECT_ID], envProject)
        XCTAssertEqual(properties[AppProperties.CONFIGURATION_ID], configurationId)
    }

    func testEmptyEnvDoesNotOverrideFile() {
        let projectId = UUID().uuidString
        let configurationId = UUID().uuidString

        AppProperties.initialize(propertiesString: """
        url=https://from-file.testit.software
        privateToken=file-token
        projectId=\(projectId)
        configurationId=\(configurationId)
        adapterMode=2
        """)

        setenv("TMS_PRIVATE_TOKEN", "", 1)
        setenv("TMS_URL", "null", 1)

        let properties = AppProperties.loadProperties()

        XCTAssertEqual(properties[AppProperties.URL], "https://from-file.testit.software")
        XCTAssertEqual(properties[AppProperties.PRIVATE_TOKEN], "file-token")
    }

    func testHasEnvironmentOverrides_FalseWhenUnset() {
        XCTAssertFalse(AppProperties.hasEnvironmentOverrides())
    }
}
