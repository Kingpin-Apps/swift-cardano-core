#if !os(WASI)
import Foundation
import Testing

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#elseif canImport(Android)
import Android
#endif

@testable import SwiftCardanoCore

@Suite("Pool metadata redirects")
struct PoolMetadataRedirectTests {
    /// Answers one request on 127.0.0.1 with a redirect to `target`.
    private func redirectOnce(to target: String) throws -> URL {
        #if canImport(Darwin)
        let listener = socket(AF_INET, SOCK_STREAM, 0)
        #else
        let listener = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
        #endif
        try #require(listener >= 0)
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = UInt32(0x7F00_0001).bigEndian
        var size = socklen_t(MemoryLayout<sockaddr_in>.size)
        let ready = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(listener, $0, size) == 0 && listen(listener, 1) == 0 && getsockname(listener, $0, &size) == 0
            }
        }
        try #require(ready)
        Thread.detachNewThread {
            let client = accept(listener, nil, nil)
            var buffer = [UInt8](repeating: 0, count: 4096)
            _ = recv(client, &buffer, buffer.count, 0)
            let answer = Array(
                "HTTP/1.1 302 Found\r\nLocation: \(target)\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".utf8)
            _ = send(client, answer, answer.count, 0)
            close(client)
            close(listener)
        }
        return try #require(URL(string: "http://127.0.0.1:\(UInt16(bigEndian: address.sin_port))/pool.json"))
    }

    @Test("a redirect away from http and https is refused with an error", .timeLimit(.minutes(1)))
    func refused() async throws {
        let url = try redirectOnce(to: "ftp://127.0.0.1/pool.json")
        await #expect(throws: CardanoCoreError.self) {
            _ = try await PoolMetadata.fetch(url: Url(url.absoluteString))
        }
    }
}
#endif
