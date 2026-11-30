import XCTest
@testable import testit_adapters_swift

final class SyncStorageVersionTests: XCTestCase {
    func testParseNumericAndChannel() throws {
        let numeric = try SyncStorageVersion.parse("v0.4.3")
        XCTAssertEqual(numeric.major, 0)
        XCTAssertEqual(numeric.minor, 4)
        XCTAssertEqual(numeric.patch, 3)
        XCTAssertEqual(numeric.tmsChannel, "")
        XCTAssertEqual(SyncStorageVersion.normalizedTag(numeric), "v0.4.3")

        let channel = try SyncStorageVersion.parse("0.4.3-tms-6.0")
        XCTAssertEqual(channel.tmsChannel, "6.0")
        XCTAssertEqual(SyncStorageVersion.normalizedTag(channel), "v0.4.3-tms-6.0")
    }

    func testSelectLatestSameMinorChannel() throws {
        let floor = try SyncStorageVersion.parse("v0.4.0")
        let selected = SyncStorageReleaseResolver.selectLatest(
            floor: floor,
            tags: ["v0.4.1", "v0.4.3", "v0.5.0", "v0.4.2-tms-6.0", "v0.3.9"]
        )
        XCTAssertEqual(selected, "v0.4.3")
    }

    func testSelectLatestRespectsTmsChannel() throws {
        let floor = try SyncStorageVersion.parse("v0.4.0-tms-6.0")
        let selected = SyncStorageReleaseResolver.selectLatest(
            floor: floor,
            tags: ["v0.4.3", "v0.4.1-tms-6.0", "v0.4.3-tms-6.0", "v0.4.2-tms-5.8"]
        )
        XCTAssertEqual(selected, "v0.4.3-tms-6.0")
    }

    func testResolvePortAction() {
        XCTAssertEqual(
            SyncStoragePortPolicy.resolvePortAction(healthOk: false, runningTestRunId: nil, myTestRunId: "a"),
            .startNew
        )
        XCTAssertEqual(
            SyncStoragePortPolicy.resolvePortAction(healthOk: true, runningTestRunId: nil, myTestRunId: "a"),
            .attach
        )
        XCTAssertEqual(
            SyncStoragePortPolicy.resolvePortAction(healthOk: true, runningTestRunId: "a", myTestRunId: "a"),
            .attach
        )
        XCTAssertEqual(
            SyncStoragePortPolicy.resolvePortAction(healthOk: true, runningTestRunId: "b", myTestRunId: "a"),
            .tryNext
        )
    }
}
