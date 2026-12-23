#if HOSTING_APPKIT
    import SwiftUI
    import Testing
    import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct WithHostedViewTests {
            private struct TestFailure: Error {}

            private let size = CGSize(width: 20, height: 20)

            @Test func `the host is closed after a synchronous body`() throws {
                let (hosted, frame) = try withHostedView(Color.red, size: size, scale: 1) { hosted in
                    (hosted, try hosted.render())
                }
                #expect(frame.pixelSize == size)
                #expect(throws: RenderingError.closed) { try hosted.render() }
            }

            @Test func `the host is closed after an asynchronous body`() async throws {
                let hosted = try await withHostedView(Color.red, size: size, scale: 1) { hosted in
                    try await hosted.waitForStableRender()
                    return hosted
                }
                #expect(throws: RenderingError.closed) { try hosted.render() }
            }

            @Test func `a host fitted to a width is closed after a synchronous body`() throws {
                let hosted = try withHostedView(Color.red.frame(height: 30), fittingWidth: 50) { hosted in
                    #expect(hosted.view.frame.size == CGSize(width: 50, height: 30))
                    return hosted
                }
                #expect(throws: RenderingError.closed) { try hosted.render() }
            }

            @Test func `a host fitted to a width is closed after an asynchronous body`() async throws {
                let hosted = try await withHostedView(Color.red.frame(height: 30), fittingWidth: 50) { hosted in
                    try await hosted.waitForStableRender()
                    return hosted
                }
                #expect(throws: RenderingError.closed) { try hosted.render() }
            }

            @Test func `an error from the body passes through after the host is closed`() async {
                var hosts: [HostedView<Color>] = []
                #expect(throws: TestFailure.self) {
                    try withHostedView(Color.red, size: size) { hosted in
                        hosts.append(hosted)
                        throw TestFailure()
                    }
                }
                await #expect(throws: TestFailure.self) {
                    try await withHostedView(Color.red, size: size) { hosted in
                        hosts.append(hosted)
                        await Task.yield()
                        throw TestFailure()
                    }
                }
                #expect(hosts.count == 2)
                for hosted in hosts {
                    #expect(throws: RenderingError.closed) { try hosted.render() }
                }
            }
        }
    }
#endif
