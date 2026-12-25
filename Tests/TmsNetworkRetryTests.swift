import XCTest
@testable import testit_adapters_swift
import AdaptersApi

final class TmsNetworkRetryTests: XCTestCase {
    func testRetriesConnectionLost() {
        let error = AdaptersApi.ErrorResponse.error(-1, nil, nil, NSError(domain: NSURLErrorDomain, code: NSURLErrorNetworkConnectionLost))
        XCTAssertTrue(TmsNetworkRetry.isTransient(error))
    }

    func testDoesNotRetryHttpError() {
        let error = AdaptersApi.ErrorResponse.error(400, nil, nil, AdaptersApi.DecodableRequestBuilderError.unsuccessfulHTTPStatusCode)
        XCTAssertFalse(TmsNetworkRetry.isTransient(error))
    }
}
