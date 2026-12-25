# Preserve Kotlin serialization metadata used by Supabase DTOs.
-keepattributes *Annotation*,Signature
-keep @kotlinx.serialization.Serializable class com.socialarcade.app.** { *; }
-keepclassmembers class com.socialarcade.app.** {
    *** Companion;
}
