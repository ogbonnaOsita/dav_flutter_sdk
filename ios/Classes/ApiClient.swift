import Foundation

/// Complete API Client for DAV Flutter SDK (iOS)
/// Handles all backend communication independently of Flutter runtime
class ApiClient {
    // Simple logging methods to avoid circular dependency with BGTaskManager
    private func infoLog(_ message: String) {
        print("ℹ️ [ApiClient] \(message)")
    }

    private func successLog(_ message: String) {
        print("✅ [ApiClient] \(message)")
    }

    private func errorLog(_ message: String) {
        print("❌ [ApiClient] \(message)")
    }

    private func warningLog(_ message: String) {
        print("⚠️ [ApiClient] \(message)")
    }

    private func debugLog(_ message: String) {
        print("🔍 [ApiClient] \(message)")
    }

    private func getBaseUrl() -> String {
        return UserDefaults.standard.string(forKey: "DAV_BASE_URL")
            ?? "https://test.polarisdigitech.net/dav/api/v1/customer/"
    }

    private func getApiKey() -> String {
        return UserDefaults.standard.string(forKey: "API_KEY") ?? ""
    }

    private func getGoogleMapsApiKey() -> String? {
        // Try UserDefaults first
        if let key = UserDefaults.standard.string(forKey: "GOOGLE_MAPS_API_KEY"), !key.isEmpty {
            return key
        }

        // Try Info.plist
        if let key = Bundle.main.object(forInfoDictionaryKey: "GoogleMapsApiKey") as? String {
            return key
        }

        return nil
    }

    // ========== PRIORITY 1: BACKEND COMMUNICATION ==========

    /// Fetch complete account information from backend
    func fetchAccountInfo(
        referenceId: String,
        completion: @escaping (Result<AccountResponse, Error>) -> Void
    ) {
        infoLog("Fetching account info for \(referenceId)")

        let apiKey = getApiKey()
        guard !apiKey.isEmpty else {
            errorLog("API key not configured")
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient",
                        code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "API key not configured"]
                    )))
            return
        }

        guard let url = URL(string: "\(getBaseUrl())fetch/\(referenceId)") else {
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient",
                        code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]
                    )))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "API-KEY")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                self.errorLog("Failed to fetch account: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: 3,
                            userInfo: [NSLocalizedDescriptionKey: "Invalid response"]
                        )))
                return
            }

            guard httpResponse.statusCode == 200 else {
                let errorMsg: String
                switch httpResponse.statusCode {
                case 404:
                    errorMsg = "Account not found"
                case 401:
                    errorMsg = "Invalid API key"
                default:
                    errorMsg = "HTTP \(httpResponse.statusCode)"
                }
                self.errorLog("Fetch account failed: \(errorMsg)")
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: httpResponse.statusCode,
                            userInfo: [NSLocalizedDescriptionKey: errorMsg]
                        )))
                return
            }

            guard let data = data else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: 4,
                            userInfo: [NSLocalizedDescriptionKey: "No data received"]
                        )))
                return
            }

            do {
                let accountResponse = try JSONDecoder().decode(AccountResponse.self, from: data)
                self.successLog(
                    "Account info fetched: \(accountResponse.id), status: \(accountResponse.status ?? "unknown")"
                )
                completion(.success(accountResponse))
            } catch {
                self.errorLog(
                    "Failed to parse account response: \(error.localizedDescription)")
                completion(.failure(error))
            }
        }

        task.resume()
    }

    /// Get just the account status (lighter than full account info)
    func getUserAccountStatus(
        referenceId: String,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        infoLog("Fetching account status for \(referenceId)")

        fetchAccountInfo(referenceId: referenceId) { result in
            switch result {
            case .success(let account):
                let status = account.status ?? "NOT_STARTED"
                self.debugLog("Account status: \(status)")
                completion(.success(status))

            case .failure:
                self.warningLog("Failed to fetch status, defaulting to NOT_STARTED")
                // Return NOT_STARTED on error rather than failing
                completion(.success("NOT_STARTED"))
            }
        }
    }

    /// Update verification status on backend
    func updateVerificationStatus(
        accountId: String,
        status: String,
        duration: Int,
        startTime: String,
        endTime: String,
        completion: @escaping (Bool) -> Void
    ) {
        infoLog("Updating verification status for \(accountId) to \(status)")

        let apiKey = getApiKey()
        guard !apiKey.isEmpty else {
            errorLog("API key not configured")
            completion(false)
            return
        }

        guard let url = URL(string: "\(getBaseUrl())verify") else {
            errorLog("Invalid URL")
            completion(false)
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "API-KEY")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let requestBody: [String: Any] = [
            "accountId": accountId,
            "status": status,
            "duration": duration,
            "startTime": startTime,
            "endTime": endTime,
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            errorLog("Failed to serialize request: \(error.localizedDescription)")
            completion(false)
            return
        }

        let task = URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                self.errorLog(
                    "Verification update network error: \(error.localizedDescription)")
                completion(false)
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(false)
                return
            }

            let success = httpResponse.statusCode == 200
            if success {
                self.successLog("Verification status updated to \(status)")
            } else {
                self.errorLog("Verification update failed: HTTP \(httpResponse.statusCode)")
            }
            completion(success)
        }

        task.resume()
    }

    // ========== PRIORITY 1: GOOGLE GEOCODING ==========

    /// Reverse geocode: Get address from coordinates
    func reverseGeocode(
        latitude: Double,
        longitude: Double,
        completion: @escaping (Result<PlaceAddress, Error>) -> Void
    ) {
        infoLog("Reverse geocoding: \(latitude), \(longitude)")

        guard let googleApiKey = getGoogleMapsApiKey() else {
            errorLog("Google Maps API key not found")
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient",
                        code: 5,
                        userInfo: [NSLocalizedDescriptionKey: "Google Maps API key not configured"]
                    )))
            return
        }

        let urlString =
            "https://maps.googleapis.com/maps/api/geocode/json?latlng=\(latitude),\(longitude)&key=\(googleApiKey)"

        performGeocodingRequest(urlString: urlString, completion: completion)
    }

    /// Get address from Google Place ID
    func getPlaceFromPlaceId(
        placeId: String,
        completion: @escaping (Result<PlaceAddress, Error>) -> Void
    ) {
        infoLog("Fetching place details for: \(placeId)")

        guard let googleApiKey = getGoogleMapsApiKey() else {
            errorLog("Google Maps API key not found")
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient",
                        code: 5,
                        userInfo: [NSLocalizedDescriptionKey: "Google Maps API key not configured"]
                    )))
            return
        }

        let urlString =
            "https://maps.googleapis.com/maps/api/place/details/json?fields=address_component,geometry,formatted_address&place_id=\(placeId)&key=\(googleApiKey)"

        guard let url = URL(string: urlString) else {
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient",
                        code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]
                    )))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                self.errorLog("Place details request failed: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: 3,
                            userInfo: [NSLocalizedDescriptionKey: "Invalid response"]
                        )))
                return
            }

            guard httpResponse.statusCode == 200 else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: httpResponse.statusCode,
                            userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode)"]
                        )))
                return
            }

            guard let data = data else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: 4,
                            userInfo: [NSLocalizedDescriptionKey: "No data received"]
                        )))
                return
            }

            do {
                guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                    let status = json["status"] as? String
                else {
                    throw NSError(
                        domain: "ApiClient",
                        code: 6,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid JSON structure"]
                    )
                }

                guard status == "OK" else {
                    throw NSError(
                        domain: "ApiClient",
                        code: 7,
                        userInfo: [NSLocalizedDescriptionKey: "Place API error: \(status)"]
                    )
                }

                guard let result = json["result"] as? [String: Any],
                    let addressComponents = result["address_components"] as? [[String: Any]],
                    let geometry = result["geometry"] as? [String: Any],
                    let location = geometry["location"] as? [String: Any],
                    let lat = location["lat"] as? Double,
                    let lng = location["lng"] as? Double
                else {
                    throw NSError(
                        domain: "ApiClient",
                        code: 8,
                        userInfo: [NSLocalizedDescriptionKey: "Could not parse address components"]
                    )
                }

                func findComponent(_ type: String) -> String {
                    for component in addressComponents {
                        if let types = component["types"] as? [String],
                            types.contains(type),
                            let longName = component["long_name"] as? String
                        {
                            return longName
                        }
                    }
                    return ""
                }

                let placeAddress = PlaceAddress(
                    streetNumber: findComponent("street_number"),
                    route: findComponent("route"),
                    administrativeAreaLevel2: findComponent("administrative_area_level_2"),
                    administrativeAreaLevel1: findComponent("administrative_area_level_1"),
                    neighborhood: findComponent("neighborhood"),
                    country: findComponent("country"),
                    latitude: lat,
                    longitude: lng
                )

                self.successLog("Place details fetched successfully")
                completion(.success(placeAddress))
            } catch {
                self.errorLog(
                    "Failed to parse place response: \(error.localizedDescription)")
                completion(.failure(error))
            }
        }

        task.resume()
    }

    /// Place Autocomplete: returns array of [description, placeId]
    func placeAutocomplete(
        input: String,
        countries: [String]?,
        completion: @escaping (Result<[[String: String]], Error>) -> Void
    ) {
        infoLog(
            "Autocomplete for: \(input), countries: \(countries?.joined(separator: ",") ?? "-")")

        guard let googleApiKey = getGoogleMapsApiKey() else {
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient", code: 5,
                        userInfo: [NSLocalizedDescriptionKey: "Google Maps API key not configured"])
                ))
            return
        }

        var components: String? = nil
        if let countries = countries, !countries.isEmpty {
            components = countries.map { "country:\($0)" }.joined(separator: "|")
        }

        var urlString =
            "https://maps.googleapis.com/maps/api/place/autocomplete/json?input=\(input.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? input)&key=\(googleApiKey)"
        if let comp = components,
            let enc = comp.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
        {
            urlString += "&components=\(enc)"
        }

        guard let url = URL(string: urlString) else {
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient", code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200, let data = data
            else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient", code: 3,
                            userInfo: [NSLocalizedDescriptionKey: "HTTP error"])))
                return
            }
            do {
                guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                    let status = json["status"] as? String
                else {
                    throw NSError(
                        domain: "ApiClient", code: 6,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid JSON structure"])
                }
                guard status == "OK" else {
                    throw NSError(
                        domain: "ApiClient", code: 7,
                        userInfo: [NSLocalizedDescriptionKey: "Places API error: \(status)"])
                }
                guard let preds = json["predictions"] as? [[String: Any]] else {
                    throw NSError(
                        domain: "ApiClient", code: 8,
                        userInfo: [NSLocalizedDescriptionKey: "Missing predictions"])
                }
                let mapped = preds.compactMap { p -> [String: String]? in
                    if let d = p["description"] as? String, let pid = p["place_id"] as? String {
                        return ["description": d, "placeId": pid]
                    }
                    return nil
                }
                completion(.success(mapped))
            } catch {
                completion(.failure(error))
            }
        }
        task.resume()
    }

    private func performGeocodingRequest(
        urlString: String,
        completion: @escaping (Result<PlaceAddress, Error>) -> Void
    ) {
        guard let url = URL(string: urlString) else {
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient",
                        code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]
                    )))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                self.errorLog("Geocoding request failed: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: 3,
                            userInfo: [NSLocalizedDescriptionKey: "Invalid response"]
                        )))
                return
            }

            guard httpResponse.statusCode == 200 else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: httpResponse.statusCode,
                            userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode)"]
                        )))
                return
            }

            guard let data = data else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient",
                            code: 4,
                            userInfo: [NSLocalizedDescriptionKey: "No data received"]
                        )))
                return
            }

            do {
                guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                    let status = json["status"] as? String
                else {
                    throw NSError(
                        domain: "ApiClient",
                        code: 6,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid JSON structure"]
                    )
                }

                guard status == "OK" else {
                    let errorMsg: String
                    switch status {
                    case "ZERO_RESULTS":
                        errorMsg = "No address found for coordinates"
                    case "INVALID_REQUEST":
                        errorMsg = "Invalid coordinates"
                    case "OVER_QUERY_LIMIT":
                        errorMsg = "Google API quota exceeded"
                    default:
                        errorMsg = "Geocoding API error: \(status)"
                    }
                    throw NSError(
                        domain: "ApiClient",
                        code: 7,
                        userInfo: [NSLocalizedDescriptionKey: errorMsg]
                    )
                }

                guard let results = json["results"] as? [[String: Any]],
                    let firstResult = results.first,
                    let addressComponents = firstResult["address_components"] as? [[String: Any]],
                    let geometry = firstResult["geometry"] as? [String: Any],
                    let location = geometry["location"] as? [String: Any],
                    let lat = location["lat"] as? Double,
                    let lng = location["lng"] as? Double
                else {
                    throw NSError(
                        domain: "ApiClient",
                        code: 8,
                        userInfo: [NSLocalizedDescriptionKey: "Could not parse address components"]
                    )
                }

                func findComponent(_ type: String) -> String {
                    for component in addressComponents {
                        if let types = component["types"] as? [String],
                            types.contains(type),
                            let longName = component["long_name"] as? String
                        {
                            return longName
                        }
                    }
                    return ""
                }

                let placeAddress = PlaceAddress(
                    streetNumber: findComponent("street_number"),
                    route: findComponent("route"),
                    administrativeAreaLevel2: findComponent("administrative_area_level_2"),
                    administrativeAreaLevel1: findComponent("administrative_area_level_1"),
                    neighborhood: findComponent("neighborhood"),
                    country: findComponent("country"),
                    latitude: lat,
                    longitude: lng
                )

                self.successLog(
                    "Reverse geocoding successful: \(placeAddress.route), \(placeAddress.administrativeAreaLevel2)"
                )
                completion(.success(placeAddress))
            } catch {
                self.errorLog(
                    "Failed to parse geocoding response: \(error.localizedDescription)")
                completion(.failure(error))
            }
        }

        task.resume()
    }

    // ========== HELPER: SYNC VERIFICATION STATE ==========

    /// Check backend status and sync with local state
    /// Prevents verification running indefinitely if backend completed
    /// - Parameter referenceId: The user's reference ID (not accountId - backend uses referenceId for fetch)
    func syncVerificationState(
        referenceId: String,
        completion: @escaping (Bool) -> Void
    ) {
        infoLog("Syncing verification state for referenceId: \(referenceId)")

        getUserAccountStatus(referenceId: referenceId) { result in
            switch result {
            case .success(let status):
                let statusUpper = status.uppercased()

                // Check if backend says verification is terminal
                let isTerminal = statusUpper == "VERIFIED" || statusUpper == "FAILED"

                if isTerminal {
                    self.infoLog(
                        "Backend status is terminal (\(status)), stopping local verification")
                    UserDefaults.standard.set(false, forKey: "VERIFICATION_IS_ACTIVE")
                    completion(false)
                } else {
                    self.debugLog("Backend status is \(status), continuing verification")
                    completion(true)
                }

            case .failure:
                self.warningLog(
                    "Could not sync state (network error), continuing verification")
                completion(true)
            }
        }
    }

    // ========== IDENTIFIER STORAGE ==========

    /// Store user's reference ID
    func setReferenceId(_ referenceId: String) {
        UserDefaults.standard.set(referenceId, forKey: "STORED_REFERENCE_ID")
        debugLog("Stored referenceId: \(referenceId)")
    }

    /// Get stored user's reference ID
    func getReferenceId() -> String? {
        return UserDefaults.standard.string(forKey: "STORED_REFERENCE_ID")
    }

    /// Store account ID (from backend)
    func setAccountId(_ accountId: String) {
        UserDefaults.standard.set(accountId, forKey: "STORED_ACCOUNT_ID")
        debugLog("Stored accountId: \(accountId)")
    }

    /// Get stored account ID
    func getAccountId() -> String? {
        return UserDefaults.standard.string(forKey: "STORED_ACCOUNT_ID")
    }

    /// Clear all stored identifiers
    func clearStoredIdentifiers() {
        UserDefaults.standard.removeObject(forKey: "STORED_REFERENCE_ID")
        UserDefaults.standard.removeObject(forKey: "STORED_ACCOUNT_ID")
        debugLog("Cleared stored identifiers")
    }

    // ========== EXISTING: ACCOUNT CREATION ==========

    /// Create account with backend (multipart form data with images)
    func createAccount(
        accountRequest: AccountRequestData,
        addressRequest: AddressRequestData,
        identityRequest: IdentityRequestData?,
        completion: @escaping (Result<AccountResponse, Error>) -> Void
    ) {
        infoLog("Creating account via API")

        let apiKey = getApiKey()
        guard !apiKey.isEmpty else {
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient", code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "API key not configured"])))
            return
        }

        guard let url = URL(string: "\(getBaseUrl())create") else {
            completion(
                .failure(
                    NSError(
                        domain: "ApiClient", code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "API-KEY")
        request.timeoutInterval = 60

        let boundary = UUID().uuidString
        request.setValue(
            "multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()

        // Helper to add form fields
        func addFormField(named name: String, value: String) {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append(
                "Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        // Add all form fields
        // Add all form fields
        addFormField(named: "referenceId", value: accountRequest.referenceId ?? "")
        addFormField(named: "platform", value: "IOS")
        addFormField(named: "firstname", value: accountRequest.firstname ?? "")
        addFormField(named: "lastname", value: accountRequest.lastname ?? "")
        addFormField(named: "dateOfBirth", value: accountRequest.dateOfBirth ?? "")
        addFormField(named: "phoneNumber", value: accountRequest.phoneNumber ?? "")
        addFormField(named: "email", value: accountRequest.email ?? "")
        addFormField(named: "status", value: "PENDING")
        addFormField(named: "gender", value: accountRequest.gender ?? "")
        addFormField(named: "houseNumber", value: addressRequest.houseNumber ?? "")
        addFormField(named: "streetName", value: addressRequest.streetName ?? "")
        addFormField(named: "areaName", value: addressRequest.areaName ?? "")
        addFormField(named: "lga", value: addressRequest.lga ?? "")
        addFormField(named: "state", value: addressRequest.state ?? "")
        addFormField(named: "nearestBusStop", value: addressRequest.nearestBusStop ?? "")
        addFormField(named: "addressType", value: addressRequest.type ?? "")
        addFormField(named: "longitude", value: "\(addressRequest.longitude)")
        addFormField(named: "latitude", value: "\(addressRequest.latitude)")

        // ALWAYS add identity fields (empty string if nil) - matching Dart behavior
        addFormField(named: "idNumber", value: identityRequest?.idNumber ?? "")
        addFormField(named: "idType", value: identityRequest?.idType ?? "")

        // Helper to add image files
        func addImageFile(named name: String, filePath: String, fileName: String) {
            let cleanPath =
                filePath.hasPrefix("file://")
                ? String(filePath.dropFirst(7))
                : filePath

            guard let imageData = try? Data(contentsOf: URL(fileURLWithPath: cleanPath)) else {
                self.warningLog("Could not read image at \(cleanPath)")
                return
            }

            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append(
                "Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(fileName)\"\r\n"
                    .data(using: .utf8)!)
            body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            body.append(imageData)
            body.append("\r\n".data(using: .utf8)!)

            self.debugLog("Added image: \(name) (\(imageData.count / 1024)KB)")
        }

        // Add image files if provided
        if let passportPath = accountRequest.passportPath {
            addImageFile(named: "passport", filePath: passportPath, fileName: "passport.jpg")
        }
        if let housePicturePath = addressRequest.housePicturePath {
            addImageFile(named: "housePicture", filePath: housePicturePath, fileName: "house.jpg")
        }
        if let utilityBillPath = addressRequest.utilityBillPicturePath {
            addImageFile(
                named: "utilityBillPicture", filePath: utilityBillPath, fileName: "utility.jpg")
        }
        if let idPicturePath = identityRequest?.idPicturePath {
            addImageFile(named: "idPicture", filePath: idPicturePath, fileName: "id.jpg")
        }

        // Close the multipart body
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                self.errorLog(
                    "Account creation network error: \(error.localizedDescription)")
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient", code: 3,
                            userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
                return
            }

            guard httpResponse.statusCode == 200 || httpResponse.statusCode == 201 else {
                let errorMsg = "Account creation failed: HTTP \(httpResponse.statusCode)"
                self.errorLog(errorMsg)
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient", code: httpResponse.statusCode,
                            userInfo: [NSLocalizedDescriptionKey: errorMsg])))
                return
            }

            guard let data = data else {
                completion(
                    .failure(
                        NSError(
                            domain: "ApiClient", code: 4,
                            userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }

            // ADD THIS: Log the raw response
            if let responseString = String(data: data, encoding: .utf8) {
                self.debugLog("Raw response: \(responseString)")
            }

            do {
                let accountResponse = try JSONDecoder().decode(AccountResponse.self, from: data)
                self.successLog("Account created: \(accountResponse.id)")
                completion(.success(accountResponse))
            } catch {
                self.errorLog(
                    "Failed to parse account response: \(error.localizedDescription)")

                // ADD THIS: More detailed error logging
                if let decodingError = error as? DecodingError {
                    switch decodingError {
                    case .keyNotFound(let key, let context):
                        self.errorLog(
                            "Missing key: \(key.stringValue) - \(context.debugDescription)")
                    case .typeMismatch(let type, let context):
                        self.errorLog(
                            "Type mismatch for type \(type) - \(context.debugDescription)")
                    case .valueNotFound(let type, let context):
                        self.errorLog(
                            "Value not found for type \(type) - \(context.debugDescription)")
                    case .dataCorrupted(let context):
                        self.errorLog("Data corrupted - \(context.debugDescription)")
                    @unknown default:
                        self.errorLog("Unknown decoding error")
                    }
                }

                completion(.failure(error))
            }
        }

        task.resume()
    }
}

// ========== DATA MODELS ==========

struct AccountRequestData {
    let referenceId: String?
    let firstname: String?
    let lastname: String?
    let dateOfBirth: String?
    let phoneNumber: String?
    let email: String?
    let gender: String?
    let passportPath: String?
}

struct AddressRequestData {
    let houseNumber: String?
    let streetName: String?
    let areaName: String?
    let lga: String?
    let state: String?
    let nearestBusStop: String?
    let type: String?
    let latitude: Double
    let longitude: Double
    let housePicturePath: String?
    let utilityBillPicturePath: String?
}

struct IdentityRequestData {
    let idNumber: String?
    let idType: String?
    let idPicturePath: String?
}

struct AccountResponse: Codable {
    let id: String
    let referenceId: String?
    let email: String?
    let phoneNumber: String?
    let firstname: String?
    let lastname: String?
    let status: String?
    let settings: VerificationSettingsResponse?
    let latitude: Double?
    let longitude: Double?

    // Custom decoding to handle id as both Int and String
    enum CodingKeys: String, CodingKey {
        case id, referenceId, email, phoneNumber, firstname, lastname, status, settings, latitude,
            longitude
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Handle id as either Int or String
        if let idInt = try? container.decode(Int.self, forKey: .id) {
            self.id = String(idInt)
        } else {
            self.id = try container.decode(String.self, forKey: .id)
        }

        // Decode other properties normally
        self.referenceId = try container.decodeIfPresent(String.self, forKey: .referenceId)
        self.email = try container.decodeIfPresent(String.self, forKey: .email)
        self.phoneNumber = try container.decodeIfPresent(String.self, forKey: .phoneNumber)
        self.firstname = try container.decodeIfPresent(String.self, forKey: .firstname)
        self.lastname = try container.decodeIfPresent(String.self, forKey: .lastname)
        self.status = try container.decodeIfPresent(String.self, forKey: .status)
        self.settings = try container.decodeIfPresent(
            VerificationSettingsResponse.self, forKey: .settings)
        self.latitude = try container.decodeIfPresent(Double.self, forKey: .latitude)
        self.longitude = try container.decodeIfPresent(Double.self, forKey: .longitude)
    }
}

struct VerificationSettingsResponse: Codable {
    let verificationWindow: Int
    let verificationThreshold: Int
    let bufferRadius: Double
}

struct PlaceAddress {
    let streetNumber: String
    let route: String
    let administrativeAreaLevel2: String
    let administrativeAreaLevel1: String
    let neighborhood: String
    let country: String
    let latitude: Double
    let longitude: Double
}
