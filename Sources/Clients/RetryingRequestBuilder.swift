import Foundation
import os.log
import AdaptersApi
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

enum TmsNetworkRetry {
    static let maxAttempts = 15
    static let backoff: [TimeInterval] = [1, 2, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4]
    private static let log = OSLog(subsystem: "TestItAdapter", category: "TmsNetworkRetry")

    static func isTransient(_ error: Error) -> Bool {
        if case let ErrorResponse.error(code, _, _, underlying) = error {
            if code >= 400 { return false }
            return isTransient(underlying)
        }
        let ns = error as NSError
        guard ns.domain == NSURLErrorDomain else { return false }
        switch ns.code {
        case NSURLErrorTimedOut,
             NSURLErrorCannotFindHost,
             NSURLErrorCannotConnectToHost,
             NSURLErrorNetworkConnectionLost,
             NSURLErrorDNSLookupFailed,
             NSURLErrorNotConnectedToInternet,
             NSURLErrorSecureConnectionFailed:
            return true
        default:
            return false
        }
    }

    static func warn(method: String, attempt: Int, delay: TimeInterval, error: Error) {
        os_log(
            "TMS %{public}@ failed (attempt %d/%d): %{public}@; retry in %.0fs",
            log: log,
            type: .default,
            method,
            attempt,
            maxAttempts,
            String(describing: error),
            delay
        )
    }
}

final class RetryingRequestBuilderFactory: RequestBuilderFactory {
    func getNonDecodableBuilder<T>() -> RequestBuilder<T>.Type {
        RetryingURLSessionRequestBuilder<T>.self
    }

    func getBuilder<T: Decodable>() -> RequestBuilder<T>.Type {
        RetryingURLSessionDecodableRequestBuilder<T>.self
    }
}

class RetryingURLSessionRequestBuilder<T>: URLSessionRequestBuilder<T>, @unchecked Sendable {
    override func execute(
        _ apiResponseQueue: DispatchQueue = AdaptersApiAPI.apiResponseQueue,
        _ completion: @escaping (Swift.Result<Response<T>, ErrorResponse>) -> Void
    ) -> RequestTask {
        retry(attempt: 1, queue: apiResponseQueue, completion: completion)
        return requestTask
    }

    fileprivate func retry(
        attempt: Int,
        queue: DispatchQueue,
        completion: @escaping (Swift.Result<Response<T>, ErrorResponse>) -> Void
    ) {
        _ = super.execute(queue) { [weak self] result in
            guard let self else {
                completion(result)
                return
            }
            if case let .failure(error) = result,
               attempt < TmsNetworkRetry.maxAttempts,
               TmsNetworkRetry.isTransient(error) {
                let delay = TmsNetworkRetry.backoff[attempt - 1]
                TmsNetworkRetry.warn(method: self.method, attempt: attempt, delay: delay, error: error)
                queue.asyncAfter(deadline: .now() + delay) {
                    self.retry(attempt: attempt + 1, queue: queue, completion: completion)
                }
                return
            }
            completion(result)
        }
    }
}

final class RetryingURLSessionDecodableRequestBuilder<T: Decodable>: URLSessionDecodableRequestBuilder<T>, @unchecked Sendable {
    override func execute(
        _ apiResponseQueue: DispatchQueue = AdaptersApiAPI.apiResponseQueue,
        _ completion: @escaping (Swift.Result<Response<T>, ErrorResponse>) -> Void
    ) -> RequestTask {
        retry(attempt: 1, queue: apiResponseQueue, completion: completion)
        return requestTask
    }

    private func retry(
        attempt: Int,
        queue: DispatchQueue,
        completion: @escaping (Swift.Result<Response<T>, ErrorResponse>) -> Void
    ) {
        _ = super.execute(queue) { [weak self] result in
            guard let self else {
                completion(result)
                return
            }
            if case let .failure(error) = result,
               attempt < TmsNetworkRetry.maxAttempts,
               TmsNetworkRetry.isTransient(error) {
                let delay = TmsNetworkRetry.backoff[attempt - 1]
                TmsNetworkRetry.warn(method: self.method, attempt: attempt, delay: delay, error: error)
                queue.asyncAfter(deadline: .now() + delay) {
                    self.retry(attempt: attempt + 1, queue: queue, completion: completion)
                }
                return
            }
            completion(result)
        }
    }
}
