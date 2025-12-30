# DAV Flutter SDK ProGuard Rules

# Keep all model classes used for Gson serialization
-keep class com.example.dav_flutter_sdk.AccountResponse { *; }
-keep class com.example.dav_flutter_sdk.VerificationSettings { *; }
-keep class com.example.dav_flutter_sdk.PlaceAddress { *; }
-keep class com.example.dav_flutter_sdk.AccountRequestData { *; }
-keep class com.example.dav_flutter_sdk.AddressRequestData { *; }
-keep class com.example.dav_flutter_sdk.IdentityRequestData { *; }

# Keep Gson annotations
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod

# Keep generic signature of classes used with Gson
-keepattributes Signature

# Gson uses generic type information stored in a class file when working with fields
-keep class com.google.gson.** { *; }
-keep class * implements com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer

# Prevent obfuscation of Kotlin metadata which Gson may need
-keep class kotlin.Metadata { *; }

# Keep all data classes in ApiClient.kt
-keep class com.example.dav_flutter_sdk.ApiClient$* { *; }
