import XCTest
@testable import SideB

/// Answers at once, then sends one byte every tenth of a second and never finishes: a reply that keeps
/// trickling in, so URLSession's own idle timeout never fires.
private final class TricklingProtocol: URLProtocol, @unchecked Sendable {
    private var timer: DispatchSourceTimer?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        let timer = DispatchSource.makeTimerSource(queue: .global())
        timer.schedule(deadline: .now(), repeating: 0.1)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            self.client?.urlProtocol(self, didLoad: Data("x".utf8))
        }
        timer.resume()
        self.timer = timer
    }

    override func stopLoading() {
        timer?.cancel()
        timer = nil
    }
}

final class URLSessionTransportTests: XCTestCase {
    func testAReplyThatKeepsTricklingInStopsAtTheTimeout() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [TricklingProtocol.self]
        let transport = URLSessionTransport(session: URLSession(configuration: configuration))
        let started = Date()
        XCTAssertThrowsError(try transport.send(URLRequest(url: URL(string: "https://example.invalid/slow")!,
                                                            timeoutInterval: 0.5)))
        XCTAssertLessThan(Date().timeIntervalSince(started), 1.5)
    }
}
