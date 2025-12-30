// Google Maps/Places API keys must not be stored in Dart. The native layers
// (Android/iOS) own verification and network configuration and expose any
// required runtime data over the method channel.

// Persisted preference keys still needed on the Dart side
// - DAV_BASE_URL: optional preference key if the host app wants to surface or
//   override a base URL for debug tooling in Dart UI. The actual backend URL
//   used for verification should be provided to native during initialization.
const DAV_BASE_URL = "DAV_BASE_URL";
