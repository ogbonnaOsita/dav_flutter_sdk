package com.example.dav_flutter_sdk

import android.content.Context
import android.content.pm.PackageManager
import com.google.gson.Gson
import com.google.gson.JsonObject
import com.google.gson.annotations.SerializedName
import okhttp3.*
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.RequestBody.Companion.asRequestBody
import java.io.File
import java.io.IOException
import java.net.URLEncoder
import java.util.concurrent.TimeUnit

/**
 * Complete API Client for DAV Flutter SDK
 * Handles all backend communication independently of Flutter runtime
 */
class ApiClient(private val context: Context, private val secureStorage: SecureStorage? = null) {
    private val logger = LocationVerificationLogger.getInstance()
    
    // Configure OkHttp with timeouts
    private val client = OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .writeTimeout(30, TimeUnit.SECONDS)
        .addInterceptor { chain ->
            // Add logging interceptor for debugging
            val request = chain.request()
            val startTime = System.currentTimeMillis()
            
            try {
                val response = chain.proceed(request)
                val duration = System.currentTimeMillis() - startTime
                
                logger.debugLog("HTTP ${response.code} ${request.url} (${duration}ms)")
                
                response
            } catch (e: Exception) {
                logger.errorLog("HTTP request failed: ${request.url} - ${e.message}")
                throw e
            }
        }
        .build()
    
    private val gson = Gson()
    
    // Use SecureStorage for base URL with fallback
    private fun getBaseUrl(): String {
        // Try secure storage first
        secureStorage?.let {
            val url = it.getString(SecureStorage.KEY_BASE_URL)
            if (url.isNotEmpty()) return url
        }
        
        // Fallback to standard prefs for backward compatibility
        val prefs = context.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
        val url = prefs.getString("DAV_BASE_URL", null)
        
        return url ?: "https://test.polarisdigitech.net/dav/api/v1/customer/"
    }
    
    // Use SecureStorage for API key with fallback
    private fun getApiKey(): String {
        // Try secure storage first
        secureStorage?.let {
            val key = it.getString(SecureStorage.KEY_API_KEY)
            if (key.isNotEmpty()) return key
        }
        
        // Fallback to standard prefs for backward compatibility
        val prefs = context.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
        val key = prefs.getString("DAV_API_KEY", null)
        
        if (key.isNullOrEmpty()) {
            logger.warningLog("⚠️ API key not found in secure storage or fallback")
        }
        
        return key ?: ""
    }
    
    // Use SecureStorage for Google Maps API key with fallback
    private fun getGoogleMapsApiKey(): String? {
        // Try secure storage first
        secureStorage?.let {
            val key = it.getString(SecureStorage.KEY_GOOGLE_MAPS_API_KEY)
            if (key.isNotEmpty()) return key
        }
        
        // Try standard SharedPreferences
        val prefs = context.getSharedPreferences("dav_verification", Context.MODE_PRIVATE)
        val prefKey = prefs.getString("GOOGLE_MAPS_API_KEY", null)
        if (!prefKey.isNullOrEmpty()) return prefKey
        
        // Try from manifest
        try {
            val ai = context.packageManager.getApplicationInfo(
                context.packageName,
                PackageManager.GET_META_DATA
            )
            return ai.metaData?.getString("com.google.android.geo.API_KEY")
        } catch (e: Exception) {
            logger.errorLog("Failed to get Google API key from manifest: ${e.message}")
        }
        
        return null
    }

    // ========== PRIORITY 1: BACKEND COMMUNICATION ==========

    /**
     * Fetch complete account information from backend
     */
    fun fetchAccountInfo(
        referenceId: String,
        callback: (Result<AccountResponse>) -> Unit
    ) {
        logger.infoLog("Fetching account info for $referenceId")
        
        val apiKey = getApiKey()
        if (apiKey.isEmpty()) {
            logger.errorLog("API key not configured")
            callback(Result.failure(Exception("API key not configured")))
            return
        }
        
        val url = "${getBaseUrl()}fetch/$referenceId"
        logger.infoLog("Request URL: $url")  // ADD THIS
        logger.infoLog("API Key (first 10 chars): ${apiKey.take(10)}...")  // ADD THIS
        
        val request = Request.Builder()
            .url(url)
            .addHeader("API-KEY", apiKey)
            .addHeader("Content-Type", "application/json")
            .get()
            .build()
        
        client.newCall(request).enqueue(object : Callback {
            override fun onFailure(call: Call, e: IOException) {
                logger.errorLog("Failed to fetch account: ${e.message}")
                callback(Result.failure(e))
            }
            
            override fun onResponse(call: Call, response: Response) {
                response.use {
                    if (!response.isSuccessful) {
                        val errorBody = response.body?.string()
                        logger.errorLog("Response body: $errorBody")
            
                        val errorMsg = when (response.code) {
                            404 -> "Account not found"
                            401 -> "Invalid API key"
                            400 -> "Bad request - $errorBody"
                            else -> "HTTP ${response.code}"
                        }
                        logger.errorLog("Fetch account failed: $errorMsg")
                        callback(Result.failure(Exception(errorMsg)))
                        return
                    }
                    
                    try {
                        val responseBody = response.body?.string()

                        if (responseBody.isNullOrEmpty()) {
                            callback(Result.failure(Exception("Empty response from server")))
                            return
                        }
                        
                        logger.debugLog("Response JSON: $responseBody")
                        
                        val account = gson.fromJson(responseBody, AccountResponse::class.java)
                        logger.successLog("Account info fetched: ${account?.id}, status: ${account?.status}")
                        callback(Result.success(account))
                    } catch (e: Exception) {
                        logger.errorLog("Failed to parse account response: ${e.message}")
                        logger.errorLog("Stack trace: ${e.stackTraceToString()}")
                        callback(Result.failure(e))
                    }
                }
            }
        })
    }

    /**
     * Get just the account status (lighter than full account info)
     */
    fun getUserAccountStatus(
        referenceId: String,
        callback: (Result<String>) -> Unit
    ) {
        logger.infoLog("Fetching account status for $referenceId")
        
        fetchAccountInfo(referenceId) { result ->
            when {
                result.isSuccess -> {
                    val status = result.getOrNull()?.status ?: "NOT_STARTED"
                    logger.debugLog("Account status: $status")
                    callback(Result.success(status))
                }
                else -> {
                    logger.warningLog("Failed to fetch status, defaulting to NOT_STARTED")
                    // Return NOT_STARTED on error rather than failing
                    callback(Result.success("NOT_STARTED"))
                }
            }
        }
    }

    /**
     * Update verification status on backend
     * This is called by workers when verification completes or fails
     */
    fun updateVerificationStatus(
        accountId: String,
        status: String,
        duration: Int,
        startTime: String,
        endTime: String,
        callback: (Boolean) -> Unit
    ) {
        logger.infoLog("Updating verification status for $accountId to $status")
        
        val apiKey = getApiKey()
        if (apiKey.isEmpty()) {
            logger.errorLog("API key not configured")
            callback(false)
            return
        }
        
        val requestBody = mapOf(
            "accountId" to accountId,
            "status" to status,
            "duration" to duration,
            "startTime" to startTime,
            "endTime" to endTime
        )
        
        val json = gson.toJson(requestBody)
        val body = RequestBody.create("application/json".toMediaType(), json)
        
        val request = Request.Builder()
            .url("${getBaseUrl()}verify")
            .addHeader("API-KEY", apiKey)
            .addHeader("Content-Type", "application/json")
            .post(body)
            .build()
        
        client.newCall(request).enqueue(object : Callback {
            override fun onFailure(call: Call, e: IOException) {
                logger.errorLog("Verification update network error: ${e.message}")
                callback(false)
            }
            
            override fun onResponse(call: Call, response: Response) {
                response.use {
                    val success = response.isSuccessful
                    if (success) {
                        logger.successLog("Verification status updated to $status")
                    } else {
                        logger.errorLog("Verification update failed: HTTP ${response.code}")
                    }
                    callback(success)
                }
            }
        })
    }

    // ========== PRIORITY 1: GOOGLE GEOCODING ==========

    /**
     * Reverse geocode: Get address from coordinates
     * Covers: getPlaceAddressFromLatLong
     */
    fun reverseGeocode(
        latitude: Double,
        longitude: Double,
        callback: (Result<PlaceAddress>) -> Unit
    ) {
        logger.infoLog("Reverse geocoding: $latitude, $longitude")
        
        val googleApiKey = getGoogleMapsApiKey()
        if (googleApiKey == null) {
            logger.errorLog("Google Maps API key not found")
            callback(Result.failure(Exception("Google Maps API key not configured")))
            return
        }
        
        val url = "https://maps.googleapis.com/maps/api/geocode/json" +
            "?latlng=$latitude,$longitude&key=$googleApiKey"
        
        performGeocodingRequest(url, latitude, longitude, callback)
    }

    /**
     * Get address from Google Place ID
     * Covers: getPlaceAddressFromPlaceId
     */
    fun getPlaceFromPlaceId(
        placeId: String,
        callback: (Result<PlaceAddress>) -> Unit
    ) {
        logger.infoLog("Fetching place details for: $placeId")
        
        val googleApiKey = getGoogleMapsApiKey()
        if (googleApiKey == null) {
            logger.errorLog("Google Maps API key not found")
            callback(Result.failure(Exception("Google Maps API key not configured")))
            return
        }
        
        val url = "https://maps.googleapis.com/maps/api/place/details/json" +
            "?fields=address_component,geometry,formatted_address" +
            "&place_id=$placeId&key=$googleApiKey"
        
        val request = Request.Builder()
            .url(url)
            .addHeader("Content-Type", "application/json")
            .get()
            .build()
        
        client.newCall(request).enqueue(object : Callback {
            override fun onFailure(call: Call, e: IOException) {
                logger.errorLog("Place details request failed: ${e.message}")
                callback(Result.failure(e))
            }
            
            override fun onResponse(call: Call, response: Response) {
                response.use {
                    if (!response.isSuccessful) {
                        callback(Result.failure(Exception("HTTP ${response.code}")))
                        return
                    }
                    
                    try {
                        val responseBody = response.body?.string()
                        if (responseBody.isNullOrEmpty()) {
                            callback(Result.failure(Exception("Empty response")))
                            return
                        }
                        
                        val json = gson.fromJson(responseBody, JsonObject::class.java)
                        val status = json.get("status").asString
                        
                        if (status != "OK") {
                            callback(Result.failure(Exception("Place API error: $status")))
                            return
                        }
                        
                        val result = json.getAsJsonObject("result")
                        val addressComponents = result.getAsJsonArray("address_components")
                        val geometry = result.getAsJsonObject("geometry")
                        val location = geometry.getAsJsonObject("location")
                        
                        fun findComponent(type: String): String {
                            for (i in 0 until addressComponents.size()) {
                                val component = addressComponents[i].asJsonObject
                                val types = component.getAsJsonArray("types")
                                for (j in 0 until types.size()) {
                                    if (types[j].asString == type) {
                                        return component.get("long_name").asString
                                    }
                                }
                            }
                            return ""
                        }
                        
                        val placeAddress = PlaceAddress(
                            streetNumber = findComponent("street_number"),
                            route = findComponent("route"),
                            administrativeAreaLevel2 = findComponent("administrative_area_level_2"),
                            administrativeAreaLevel1 = findComponent("administrative_area_level_1"),
                            neighborhood = findComponent("neighborhood"),
                            country = findComponent("country"),
                            latitude = location.get("lat").asDouble,
                            longitude = location.get("lng").asDouble
                        )
                        
                        logger.successLog("Place details fetched successfully")
                        callback(Result.success(placeAddress))
                    } catch (e: Exception) {
                        logger.errorLog("Failed to parse place response: ${e.message}")
                        callback(Result.failure(e))
                    }
                }
            }
        })
    }

    /**
     * Place Autocomplete: returns list of predictions (description + placeId)
     */
    fun placeAutocomplete(
        input: String,
        countries: List<String>?,
        callback: (Result<List<Prediction>>) -> Unit
    ) {
        logger.infoLog("Autocomplete for: $input, countries: ${countries?.joinToString(",")}")

        val googleApiKey = getGoogleMapsApiKey()
        if (googleApiKey == null) {
            logger.errorLog("Google Maps API key not found")
            callback(Result.failure(Exception("Google Maps API key not configured")))
            return
        }

        val components = countries?.takeIf { it.isNotEmpty() }?.joinToString("|") { "country:$it" }
        val encodedInput = try { URLEncoder.encode(input, "UTF-8") } catch (e: Exception) { input }
        val urlBuilder = StringBuilder("https://maps.googleapis.com/maps/api/place/autocomplete/json")
            .append("?input=").append(encodedInput)
            .append("&key=").append(googleApiKey)
        if (!components.isNullOrEmpty()) {
            val encodedComponents = try { URLEncoder.encode(components, "UTF-8") } catch (e: Exception) { components }
            urlBuilder.append("&components=").append(encodedComponents)
        }

        val request = Request.Builder()
            .url(urlBuilder.toString())
            .addHeader("Content-Type", "application/json")
            .get()
            .build()

        client.newCall(request).enqueue(object : Callback {
            override fun onFailure(call: Call, e: IOException) {
                logger.errorLog("Autocomplete request failed: ${e.message}")
                callback(Result.failure(e))
            }

            override fun onResponse(call: Call, response: Response) {
                response.use {
                    if (!response.isSuccessful) {
                        callback(Result.failure(Exception("HTTP ${response.code}")))
                        return
                    }

                    try {
                        val responseBody = response.body?.string()
                        if (responseBody.isNullOrEmpty()) {
                            callback(Result.failure(Exception("Empty response")))
                            return
                        }

                        val json = gson.fromJson(responseBody, JsonObject::class.java)
                        val status = json.get("status").asString
                        if (status != "OK") {
                            callback(Result.failure(Exception("Places API error: $status")))
                            return
                        }

                        val preds = mutableListOf<Prediction>()
                        val arr = json.getAsJsonArray("predictions")
                        for (i in 0 until arr.size()) {
                            val p = arr[i].asJsonObject
                            val desc = p.get("description").asString
                            val placeId = p.get("place_id").asString
                            preds.add(Prediction(description = desc, placeId = placeId))
                        }
                        callback(Result.success(preds))
                    } catch (e: Exception) {
                        logger.errorLog("Failed to parse autocomplete: ${e.message}")
                        callback(Result.failure(e))
                    }
                }
            }
        })
    }

    data class Prediction(
        val description: String,
        val placeId: String
    )

    private fun performGeocodingRequest(
        url: String,
        latitude: Double,
        longitude: Double,
        callback: (Result<PlaceAddress>) -> Unit
    ) {
        val request = Request.Builder()
            .url(url)
            .addHeader("Content-Type", "application/json")
            .get()
            .build()
        
        client.newCall(request).enqueue(object : Callback {
            override fun onFailure(call: Call, e: IOException) {
                logger.errorLog("Geocoding request failed: ${e.message}")
                callback(Result.failure(e))
            }
            
            override fun onResponse(call: Call, response: Response) {
                response.use {
                    if (!response.isSuccessful) {
                        callback(Result.failure(Exception("HTTP ${response.code}")))
                        return
                    }
                    
                    try {
                        val responseBody = response.body?.string()
                        if (responseBody.isNullOrEmpty()) {
                            callback(Result.failure(Exception("Empty response")))
                            return
                        }
                        
                        val json = gson.fromJson(responseBody, JsonObject::class.java)
                        val status = json.get("status").asString
                        
                        if (status != "OK") {
                            val errorMsg = when (status) {
                                "ZERO_RESULTS" -> "No address found for coordinates"
                                "INVALID_REQUEST" -> "Invalid coordinates"
                                "OVER_QUERY_LIMIT" -> "Google API quota exceeded"
                                else -> "Geocoding API error: $status"
                            }
                            callback(Result.failure(Exception(errorMsg)))
                            return
                        }
                        
                        val results = json.getAsJsonArray("results")
                        if (results.size() == 0) {
                            callback(Result.failure(Exception("No results found")))
                            return
                        }
                        
                        val firstResult = results[0].asJsonObject
                        val addressComponents = firstResult.getAsJsonArray("address_components")
                        val geometry = firstResult.getAsJsonObject("geometry")
                        val location = geometry.getAsJsonObject("location")
                        
                        fun findComponent(type: String): String {
                            for (i in 0 until addressComponents.size()) {
                                val component = addressComponents[i].asJsonObject
                                val types = component.getAsJsonArray("types")
                                for (j in 0 until types.size()) {
                                    if (types[j].asString == type) {
                                        return component.get("long_name").asString
                                    }
                                }
                            }
                            return ""
                        }
                        
                        val placeAddress = PlaceAddress(
                            streetNumber = findComponent("street_number"),
                            route = findComponent("route"),
                            administrativeAreaLevel2 = findComponent("administrative_area_level_2"),
                            administrativeAreaLevel1 = findComponent("administrative_area_level_1"),
                            neighborhood = findComponent("neighborhood"),
                            country = findComponent("country"),
                            latitude = location.get("lat").asDouble,
                            longitude = location.get("lng").asDouble
                        )
                        
                        logger.successLog("Reverse geocoding successful: ${placeAddress.route}, ${placeAddress.administrativeAreaLevel2}")
                        callback(Result.success(placeAddress))
                    } catch (e: Exception) {
                        logger.errorLog("Failed to parse geocoding response: ${e.message}")
                        callback(Result.failure(e))
                    }
                }
            }
        })
    }

    // ========== HELPER: SYNC VERIFICATION STATE ==========

    /**
     * Check backend status and sync with local state
     * Prevents verification running indefinitely if backend completed
     * @param referenceId The user's reference ID (not accountId - backend uses referenceId for fetch)
     */
    fun syncVerificationState(
        referenceId: String,
        callback: (shouldContinue: Boolean) -> Unit
    ) {
        logger.infoLog("Syncing verification state for referenceId: $referenceId")
        
        getUserAccountStatus(referenceId) { result ->
            if (result.isSuccess) {
                val status = result.getOrNull() ?: "NOT_STARTED"
                
                // Check if backend says verification is terminal
                val isTerminal = status == "VERIFIED" || status == "FAILED"
                
                if (isTerminal) {
                    logger.infoLog("Backend status is terminal ($status), stopping local verification")
                    
                    // Update local state
                    val stateManager = VerificationStateManager(context)
                    stateManager.setVerificationActive(false)
                    
                    callback(false) // Don't continue
                } else {
                    logger.debugLog("Backend status is $status, continuing verification")
                    callback(true) // Continue
                }
            } else {
                // On network error, assume we should continue
                // Don't stop verification due to temporary network issues
                logger.warningLog("Could not sync state (network error), continuing verification")
                callback(true)
            }
        }
    }

    /**
     * Helper to check if API is properly configured
     */
    fun isConfigured(): Boolean {
        val hasApiKey = getApiKey().isNotEmpty()
        val hasBaseUrl = getBaseUrl().isNotEmpty()
        
        if (!hasApiKey) {
            logger.errorLog("API client not configured: Missing API key")
        }
        
        return hasApiKey && hasBaseUrl
    }
    
    /**
     * Get configuration status for debugging
     */
    fun getConfigStatus(): Map<String, Any> {
        val apiKey = getApiKey()
        val baseUrl = getBaseUrl()
        
        return mapOf(
            "has_api_key" to apiKey.isNotEmpty(),
            "api_key_length" to apiKey.length,
            "api_key_preview" to if (apiKey.length >= 10) "${apiKey.take(10)}..." else "[empty]",
            "base_url" to baseUrl,
            "using_secure_storage" to (secureStorage != null)
        )
    }

    // ========== EXISTING: ACCOUNT CREATION ==========
    
    /**
     * Create account with backend (multipart form data with images)
     */
    fun createAccount(
        accountRequest: AccountRequestData,
        addressRequest: AddressRequestData,
        identityRequest: IdentityRequestData?,
        callback: (Result<AccountResponse>) -> Unit
    ) {
        logger.infoLog("Creating account via API")
        
        val apiKey = getApiKey()
        if (apiKey.isEmpty()) {
            callback(Result.failure(Exception("API key not configured")))
            return
        }
        
        logger.debugLog("Account data: referenceId=${accountRequest.referenceId}, " +
            "firstname=${accountRequest.firstname}, lastname=${accountRequest.lastname}, " +
            "email=${accountRequest.email}, phone=${accountRequest.phoneNumber}")
        logger.debugLog("Address data: lat=${addressRequest.latitude}, lng=${addressRequest.longitude}, " +
            "houseNumber=${addressRequest.houseNumber}, street=${addressRequest.streetName}")
        
        try {
            val requestBody = MultipartBody.Builder()
                .setType(MultipartBody.FORM)
                .addFormDataPart("referenceId", accountRequest.referenceId ?: "")
                .addFormDataPart("platform", "Android")
                .addFormDataPart("firstname", accountRequest.firstname ?: "")
                .addFormDataPart("lastname", accountRequest.lastname ?: "")
                .addFormDataPart("dateOfBirth", accountRequest.dateOfBirth ?: "")
                .addFormDataPart("phoneNumber", accountRequest.phoneNumber ?: "")
                .addFormDataPart("email", accountRequest.email ?: "")
                .addFormDataPart("status", "PENDING")
                .addFormDataPart("gender", accountRequest.gender ?: "")
                .addFormDataPart("houseNumber", addressRequest.houseNumber ?: "")
                .addFormDataPart("streetName", addressRequest.streetName ?: "")
                .addFormDataPart("areaName", addressRequest.areaName ?: "")
                .addFormDataPart("lga", addressRequest.lga ?: "")
                .addFormDataPart("state", addressRequest.state ?: "")
                .addFormDataPart("nearestBusStop", addressRequest.nearestBusStop ?: "")
                .addFormDataPart("addressType", addressRequest.type ?: "")
                .addFormDataPart("longitude", addressRequest.longitude.toString())
                .addFormDataPart("latitude", addressRequest.latitude.toString())
                // ALWAYS add idNumber and idType (empty string if null)
                .addFormDataPart("idNumber", identityRequest?.idNumber ?: "")
                .addFormDataPart("idType", identityRequest?.idType ?: "")
            
            // Add image files
            accountRequest.passportPath?.let { path ->
                addImageToRequest(requestBody, "passport", path, "passport.jpg")
            }
            addressRequest.housePicturePath?.let { path ->
                addImageToRequest(requestBody, "housePicture", path, "house.jpg")
            }
            addressRequest.utilityBillPicturePath?.let { path ->
                addImageToRequest(requestBody, "utilityBillPicture", path, "utility.jpg")
            }
            identityRequest?.idPicturePath?.let { path ->
                addImageToRequest(requestBody, "idPicture", path, "id.jpg")
            }
            
            val request = Request.Builder()
                .url("${getBaseUrl()}create")
                .addHeader("API-KEY", apiKey)
                .post(requestBody.build())
                .build()
            
            client.newCall(request).enqueue(object : Callback {
                override fun onFailure(call: Call, e: IOException) {
                    logger.errorLog("Account creation network error: ${e.message}")
                    callback(Result.failure(e))
                }
                
                override fun onResponse(call: Call, response: Response) {
                    response.use {
                        if (!response.isSuccessful) {
                            val errorBody = response.body?.string()
                            logger.errorLog("Response body: $errorBody")
                            
                            val errorMsg = "Account creation failed: HTTP ${response.code}"
                            logger.errorLog(errorMsg)
                            callback(Result.failure(Exception(errorMsg)))
                            return
                        }
                        
                        try {
                            val responseBody = response.body?.string()
                            if (responseBody.isNullOrEmpty()) {
                                callback(Result.failure(Exception("Empty response from server")))
                                return
                            }
                            
                            logger.debugLog("Response JSON: $responseBody")
                            
                            val accountResponse = gson.fromJson(responseBody, AccountResponse::class.java)
                            logger.successLog("Account created: ${accountResponse?.id}")
                            callback(Result.success(accountResponse))
                        } catch (e: Exception) {
                            logger.errorLog("Failed to parse account response: ${e.message}")
                            logger.errorLog("Stack trace: ${e.stackTraceToString()}")
                            callback(Result.failure(e))
                        }
                    }
                }
            })
        } catch (e: Exception) {
            logger.errorLog("Error preparing account creation: ${e.message}")
            callback(Result.failure(e))
        }
    }

    private fun addImageToRequest(
        builder: MultipartBody.Builder,
        fieldName: String,
        filePath: String,
        fileName: String
    ) {
        try {
            val cleanPath = if (filePath.startsWith("file://")) {
                filePath.substring(7)
            } else {
                filePath
            }
            
            val file = File(cleanPath)
            if (!file.exists()) {
                logger.warningLog("Image file not found: $cleanPath")
                return
            }
            
            val mediaType = "image/jpeg".toMediaType()
            val requestBody = file.asRequestBody(mediaType)
            builder.addFormDataPart(fieldName, fileName, requestBody)
            
            logger.debugLog("Added image: $fieldName (${file.length() / 1024}KB)")
        } catch (e: Exception) {
            logger.errorLog("Error adding image $fieldName: ${e.message}")
        }
    }
}

// ========== DATA MODELS ==========

data class AccountRequestData(
    val referenceId: String?,
    val firstname: String?,
    val lastname: String?,
    val dateOfBirth: String?,
    val phoneNumber: String?,
    val email: String?,
    val gender: String?,
    val passportPath: String?
)

data class AddressRequestData(
    val houseNumber: String?,
    val streetName: String?,
    val areaName: String?,
    val lga: String?,
    val state: String?,
    val nearestBusStop: String?,
    val type: String?,
    val latitude: Double,
    val longitude: Double,
    val housePicturePath: String?,
    val utilityBillPicturePath: String?
)

data class IdentityRequestData(
    val idNumber: String?,
    val idType: String?,
    val idPicturePath: String?
)

data class AccountResponse(
    @SerializedName("id") val id: String? = null,
    @SerializedName("referenceId") val referenceId: String? = null,
    @SerializedName("email") val email: String? = null,
    @SerializedName("phoneNumber") val phoneNumber: String? = null,
    @SerializedName("firstname") val firstname: String? = null,
    @SerializedName("lastname") val lastname: String? = null,
    @SerializedName("status") val status: String? = null,
    @SerializedName("settings") val settings: VerificationSettings? = null,
    @SerializedName("latitude") val latitude: Double? = null,
    @SerializedName("longitude") val longitude: Double? = null
)

data class VerificationSettings(
    @SerializedName("verificationWindow") val verificationWindow: Long = 0L,
    @SerializedName("verificationThreshold") val verificationThreshold: Long = 0L,
    @SerializedName("bufferRadius") val bufferRadius: Double = 0.0
)

data class PlaceAddress(
    val streetNumber: String,
    val route: String,
    val administrativeAreaLevel2: String,
    val administrativeAreaLevel1: String,
    val neighborhood: String,
    val country: String,
    val latitude: Double,
    val longitude: Double
)