//
//  NetworkDiagnostics.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation
import Network
import SystemConfiguration

/// Comprehensive network diagnostics for debugging connectivity issues
class NetworkDiagnostics {
    private let logger = Logger.shared
    
    /// Run all diagnostic tests
    func runFullDiagnostics(host: String = "app.noteware.dev") async {
        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━", category: "Diagnostics")
        logger.info("🔍 Running Network Diagnostics", category: "Diagnostics")
        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━", category: "Diagnostics")
        
        // 1. Check basic network connectivity
        await checkInternetConnectivity()
        
        // 2. Check DNS resolution
        await checkDNSResolution(host: host)
        
        // 3. Check reachability
        checkReachability(host: host)
        
        // 4. Test raw socket connection
        await testSocketConnection(host: host, port: 443)
        
        // 5. Test URLSession connectivity
        await testURLSessionConnection(host: host)
        
        // 6. Check app sandbox and entitlements
        checkSandboxStatus()
        
        // 7. Check system proxy settings
        checkProxySettings()
        
        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━", category: "Diagnostics")
        logger.info("✅ Diagnostics Complete", category: "Diagnostics")
        logger.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━", category: "Diagnostics")
    }
    
    // MARK: - Individual Tests
    
    /// Check basic internet connectivity
    private func checkInternetConnectivity() async {
        logger.info("", category: "Diagnostics")
        logger.info("1️⃣ Checking Internet Connectivity...", category: "Diagnostics")
        
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "NetworkMonitor")
        
        await withCheckedContinuation { continuation in
            monitor.pathUpdateHandler = { path in
                if path.status == .satisfied {
                    self.logger.info("✅ Internet is available", category: "Diagnostics")
                    self.logger.info("   Connection type: \(self.connectionType(path))", category: "Diagnostics")
                    self.logger.info("   Is expensive: \(path.isExpensive)", category: "Diagnostics")
                    self.logger.info("   Is constrained: \(path.isConstrained)", category: "Diagnostics")
                } else {
                    self.logger.error("❌ No internet connection", category: "Diagnostics")
                    self.logger.error("   Status: \(path.status)", category: "Diagnostics")
                }
                monitor.cancel()
                continuation.resume()
            }
            monitor.start(queue: queue)
        }
    }
    
    /// Check DNS resolution
    private func checkDNSResolution(host: String) async {
        logger.info("", category: "Diagnostics")
        logger.info("2️⃣ Checking DNS Resolution...", category: "Diagnostics")
        
        let hostRef = CFHostCreateWithName(nil, host as CFString).takeRetainedValue()
        var success: DarwinBoolean = false
        
        CFHostStartInfoResolution(hostRef, .addresses, nil)
        
        if let addresses = CFHostGetAddressing(hostRef, &success)?.takeUnretainedValue() as? [Data] {
            logger.info("✅ DNS resolved \(host) to \(addresses.count) address(es)", category: "Diagnostics")
            for (index, address) in addresses.enumerated().prefix(5) {
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                let result = address.withUnsafeBytes { bytes -> Int32 in
                    guard let sockaddr = bytes.bindMemory(to: sockaddr.self).baseAddress else {
                        return -1
                    }
                    return getnameinfo(sockaddr, socklen_t(address.count), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST)
                }
                if result == 0, let ip = String(validatingUTF8: hostname) {
                    logger.info("   Address \(index + 1): \(ip)", category: "Diagnostics")
                }
            }
        } else {
            logger.error("❌ DNS resolution FAILED for \(host)", category: "Diagnostics")
            logger.error("   This indicates DNS is not working", category: "Diagnostics")
        }
    }
    
    /// Check reachability using SystemConfiguration
    private func checkReachability(host: String) {
        logger.info("", category: "Diagnostics")
        logger.info("3️⃣ Checking Reachability (SystemConfiguration)...", category: "Diagnostics")
        
        guard let reachability = SCNetworkReachabilityCreateWithName(nil, host) else {
            logger.error("❌ Could not create reachability reference", category: "Diagnostics")
            return
        }
        
        var flags = SCNetworkReachabilityFlags()
        guard SCNetworkReachabilityGetFlags(reachability, &flags) else {
            logger.error("❌ Could not get reachability flags", category: "Diagnostics")
            return
        }
        
        let isReachable = flags.contains(.reachable)
        let needsConnection = flags.contains(.connectionRequired)
        let canConnectAutomatically = flags.contains(.connectionOnDemand) || flags.contains(.connectionOnTraffic)
        let canConnectWithoutUserInteraction = canConnectAutomatically && !flags.contains(.interventionRequired)
        
        let isNetworkReachable = isReachable && (!needsConnection || canConnectWithoutUserInteraction)
        
        if isNetworkReachable {
            logger.info("✅ Host is reachable", category: "Diagnostics")
        } else {
            logger.error("❌ Host is NOT reachable", category: "Diagnostics")
        }
        
        logger.info("   Flags: \(flags)", category: "Diagnostics")
        logger.info("   - Reachable: \(isReachable)", category: "Diagnostics")
        logger.info("   - Needs Connection: \(needsConnection)", category: "Diagnostics")
        logger.info("   - Can Connect Automatically: \(canConnectAutomatically)", category: "Diagnostics")
    }
    
    /// Test socket connection using NWConnection
    private func testSocketConnection(host: String, port: UInt16) async {
        logger.info("", category: "Diagnostics")
        logger.info("4️⃣ Testing Socket Connection to \(host):\(port)...", category: "Diagnostics")
        
        let connection = NWConnection(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(rawValue: port)!,
            using: .tcp
        )
        
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            var hasResumed = false
            
            connection.stateUpdateHandler = { state in
                if hasResumed { return }
                
                switch state {
                case .ready:
                    self.logger.info("✅ TCP connection established successfully", category: "Diagnostics")
                    connection.cancel()
                    hasResumed = true
                    continuation.resume()
                    
                case .failed(let error):
                    self.logger.error("❌ TCP connection failed: \(error)", category: "Diagnostics")
                    self.logger.error("   Error domain: \(error as NSError)", category: "Diagnostics")
                    connection.cancel()
                    hasResumed = true
                    continuation.resume()
                    
                case .waiting(let error):
                    self.logger.warning("⏳ TCP connection waiting: \(error)", category: "Diagnostics")
                    
                case .setup:
                    self.logger.debug("🔧 TCP connection setup", category: "Diagnostics")
                    
                case .preparing:
                    self.logger.debug("🔧 TCP connection preparing", category: "Diagnostics")
                    
                case .cancelled:
                    if !hasResumed {
                        self.logger.warning("⚠️ TCP connection cancelled", category: "Diagnostics")
                        hasResumed = true
                        continuation.resume()
                    }
                    
                @unknown default:
                    break
                }
            }
            
            connection.start(queue: .global())
            
            // Timeout after 10 seconds
            DispatchQueue.global().asyncAfter(deadline: .now() + 10) {
                if !hasResumed {
                    self.logger.error("❌ TCP connection timed out after 10 seconds", category: "Diagnostics")
                    connection.cancel()
                    hasResumed = true
                    continuation.resume()
                }
            }
        }
    }
    
    /// Test URLSession connection
    private func testURLSessionConnection(host: String) async {
        logger.info("", category: "Diagnostics")
        logger.info("5️⃣ Testing URLSession Connection...", category: "Diagnostics")
        
        let url = URL(string: "https://\(host)")!
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = 10
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                logger.info("✅ URLSession connected successfully", category: "Diagnostics")
                logger.info("   Status code: \(httpResponse.statusCode)", category: "Diagnostics")
                logger.info("   Headers: \(httpResponse.allHeaderFields)", category: "Diagnostics")
            }
        } catch {
            logger.error("❌ URLSession connection failed", category: "Diagnostics")
            logger.error("   Error: \(error)", category: "Diagnostics")
            
            if let urlError = error as? URLError {
                logger.error("   URLError code: \(urlError.code.rawValue)", category: "Diagnostics")
                logger.error("   URLError description: \(urlError.localizedDescription)", category: "Diagnostics")
            }
        }
    }
    
    /// Check sandbox status and entitlements
    private func checkSandboxStatus() {
        logger.info("", category: "Diagnostics")
        logger.info("6️⃣ Checking App Sandbox Status...", category: "Diagnostics")
        
        var staticCode: SecStaticCode?
        if let bundleURL = Bundle.main.bundleURL as CFURL? {
            let status = SecStaticCodeCreateWithPath(bundleURL, SecCSFlags(), &staticCode)
            if status == errSecSuccess, let staticCode = staticCode {
                var information: CFDictionary?
                let infoStatus = SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &information)
                if infoStatus == errSecSuccess, let info = information as? [String: Any] {
                    if let entitlements = info[kSecCodeInfoEntitlementsDict as String] as? [String: Any] {
                        let sandbox = entitlements["com.apple.security.app-sandbox"] as? Bool ?? false
                        let networkClient = entitlements["com.apple.security.network.client"] as? Bool ?? false
                        let networkServer = entitlements["com.apple.security.network.server"] as? Bool ?? false
                        
                        if sandbox {
                            logger.info("📦 App Sandbox: ENABLED", category: "Diagnostics")
                        } else {
                            logger.warning("⚠️ App Sandbox: DISABLED", category: "Diagnostics")
                        }
                        
                        if networkClient {
                            logger.info("✅ Network Client Entitlement: PRESENT", category: "Diagnostics")
                        } else {
                            logger.error("❌ Network Client Entitlement: MISSING", category: "Diagnostics")
                            logger.error("   → This is likely the problem!", category: "Diagnostics")
                            logger.error("   → Add 'com.apple.security.network.client = true' to your entitlements", category: "Diagnostics")
                        }
                        
                        logger.info("   Network Server: \(networkServer)", category: "Diagnostics")
                        
                        // Log all entitlements for reference
                        logger.debug("   All entitlements:", category: "Diagnostics")
                        for (key, value) in entitlements {
                            logger.debug("     \(key): \(value)", category: "Diagnostics")
                        }
                    } else {
                        logger.warning("⚠️ No entitlements found", category: "Diagnostics")
                    }
                }
            }
        }
    }
    
    /// Check system proxy settings
    private func checkProxySettings() {
        logger.info("", category: "Diagnostics")
        logger.info("7️⃣ Checking Proxy Settings...", category: "Diagnostics")
        
        if let proxies = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] {
            let httpEnable = proxies["HTTPEnable"] as? Int ?? 0
            let httpsEnable = proxies["HTTPSEnable"] as? Int ?? 0
            
            if httpEnable == 0 && httpsEnable == 0 {
                logger.info("✅ No HTTP/HTTPS proxy configured", category: "Diagnostics")
            } else {
                logger.warning("⚠️ Proxy is configured:", category: "Diagnostics")
                if httpEnable == 1 {
                    logger.info("   HTTP Proxy: \(proxies["HTTPProxy"] ?? "unknown"):\(proxies["HTTPPort"] ?? "")", category: "Diagnostics")
                }
                if httpsEnable == 1 {
                    logger.info("   HTTPS Proxy: \(proxies["HTTPSProxy"] ?? "unknown"):\(proxies["HTTPSPort"] ?? "")", category: "Diagnostics")
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func connectionType(_ path: NWPath) -> String {
        if path.usesInterfaceType(.wifi) {
            return "WiFi"
        } else if path.usesInterfaceType(.cellular) {
            return "Cellular"
        } else if path.usesInterfaceType(.wiredEthernet) {
            return "Ethernet"
        } else if path.usesInterfaceType(.loopback) {
            return "Loopback"
        } else {
            return "Other"
        }
    }
}
