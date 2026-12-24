// swift-tools-version: 6.0
import PackageDescription

// Pure-Swift engine. E-17~20 (#68): Rust core removed — PRD §2 T1.4 evaluation
// concluded pure Swift (FBAXTreeReducer + JSONDecoder) covers Sanitizer+AXTree;
// the FFI boundary + FBCoreRustBuilder plugin + rust/ tree + useRustCore path
// were deleted. No plugin, no unsafeFlags, no absolute link paths.
//
// Ubuntu compatibility (2026-12): the live engine core (WKWebView host window,
// session manager, action driver, CDP shim, UDS routes, Keychain credentials,
// Chrome/Edge/Firefox cookie import) is macOS-only — WebKit/AppKit/Security/
// CommonCrypto have no Linux equivalents and the PRD scopes the product to
// macOS 14+. On Linux the FusionBrowser target is a LIBRARY of the portable
// core (codec / framing / auth / config / scheduler / AXTree reducer+sanitizer /
// logger / watchdog / profile registry / stream hub / visual locator) so
// `swift build` + `swift test` run the deterministic suite on Linux CI. The
// executable and the macOS-only sources are NOT built on Linux.
#if os(Linux)
let linuxExcludedSources: [String] = [
    // WebKit + AppKit engine core (WKWebView host, NSApplication entry).
    "main.swift", "WebView.swift", "SessionManager.swift", "ActionDriver.swift",
    // CDP shim + UDS routes depend on FBSessionManager (WebKit-bound).
    "CDPServer.swift", "UDSServer.swift",
    // Keychain (Security), CommonCrypto AES, Security+SQLite3 cookie readers.
    "Credentials.swift", "CookieCrypto.swift", "BrowserCookieImport.swift",
]
let linuxExcludedTests: [String] = [
    // Test files whose subjects live in the macOS-only sources above.
    "CDPServerTests.swift", "CDPL8To13Tests.swift", "IntegrationTests.swift",
    "Audit1016Tests.swift", "CredentialTests.swift", "CookieCryptoTests.swift",
    "BrowserCookieImportTests.swift", "UDSConcurrencyTests.swift",
    "NodeCapacityTests.swift",
]
let package = Package(
    name: "fusion-browser",
    products: [
        .library(name: "FusionBrowser", targets: ["FusionBrowser"]),
    ],
    dependencies: [
        // Linux SHA256 (Auth.swift token hashing). Apple CryptoKit covers macOS;
        // swift-crypto is attached ONLY to the Linux target below — the macOS
        // target keeps importing CryptoKit and never links this.
        .package(url: "https://github.com/apple/swift-crypto.git", from: "3.0.0"),
    ],
    targets: [
        .target(
            name: "FusionBrowser",
            dependencies: [
                .product(name: "Crypto", package: "swift-crypto"),
            ],
            path: "Sources/FusionBrowser",
            exclude: linuxExcludedSources
        ),
        .testTarget(
            name: "FusionBrowserTests",
            dependencies: ["FusionBrowser"],
            path: "Tests/FusionBrowserTests",
            exclude: linuxExcludedTests
        ),
    ],
    swiftLanguageModes: [.v5]
)
#else
let package = Package(
    name: "fusion-browser",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "fusion-browser", targets: ["FusionBrowser"]),
    ],
    targets: [
        .executableTarget(
            name: "FusionBrowser",
            path: "Sources/FusionBrowser"
        ),
        .testTarget(
            name: "FusionBrowserTests",
            dependencies: ["FusionBrowser"],
            path: "Tests/FusionBrowserTests"
        ),
    ],
    swiftLanguageModes: [.v5]
)
#endif
