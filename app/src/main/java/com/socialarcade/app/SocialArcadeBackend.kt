package com.socialarcade.app

import android.content.Intent
import io.github.jan.supabase.createSupabaseClient
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.auth.FlowType
import io.github.jan.supabase.auth.handleDeeplinks
import io.github.jan.supabase.auth.providers.Google
import io.github.jan.supabase.auth.providers.builtin.Email
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.from
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put

/**
 * Shared Supabase Auth is used by LinErse and Social Arcade.
 * Social Arcade application data is isolated in sa_* tables.
 * Never place a service_role key in this Android client.
 */
object SocialArcadeBackend {
    private val authSuccessEvents = MutableSharedFlow<Unit>(replay = 1)
    val authSuccess = authSuccessEvents.asSharedFlow()

    val client = createSupabaseClient(
        supabaseUrl = BuildConfig.SUPABASE_URL,
        supabaseKey = BuildConfig.SUPABASE_PUBLISHABLE_KEY
    ) {
        install(Auth) {
            flowType = FlowType.PKCE
            scheme = "socialarcade"
            host = "auth-callback"
        }
        install(Postgrest)
    }

    fun handleDeepLink(intent: Intent) {
        client.handleDeeplinks(
            intent = intent,
            onSessionSuccess = { authSuccessEvents.tryEmit(Unit) }
        )
    }

    fun currentUserId(): String? = client.auth.currentUserOrNull()?.id

    suspend fun signIn(email: String, password: String) {
        client.auth.signInWith(Email) {
            this.email = email.trim()
            this.password = password
        }
    }

    suspend fun signUp(email: String, password: String, displayName: String) {
        client.auth.signUpWith(Email) {
            this.email = email.trim()
            this.password = password
            data = buildJsonObject {
                put("display_name", displayName.trim())
                put("full_name", displayName.trim())
                put("signup_app", "social_arcade")
            }
        }
    }

    suspend fun signInWithGoogle() {
        client.auth.signInWith(Google)
    }

    suspend fun signOut() {
        client.auth.signOut()
    }

    suspend fun getSocialArcadeProfile(userId: String): SocialArcadeProfileRow? {
        return client.from("sa_profiles").select {
            filter {
                eq("user_id", userId)
            }
        }.decodeList<SocialArcadeProfileRow>().firstOrNull()
    }

    suspend fun hasSocialArcadeProfile(userId: String): Boolean =
        getSocialArcadeProfile(userId) != null

    suspend fun saveSocialArcadeProfile(userId: String, username: String, displayName: String) {
        client.from("sa_profiles").insert(
            SocialArcadeProfileInsert(
                userId = userId,
                username = username.trim().lowercase(),
                displayName = displayName.trim()
            )
        )
    }

    suspend fun updateSocialArcadeProfile(userId: String, username: String, displayName: String, bio: String) {
        client.from("sa_profiles").update({
            set("username", username.trim().lowercase())
            set("display_name", displayName.trim())
            set("bio", bio.take(160))
        }) {
            filter {
                eq("user_id", userId)
            }
        }
    }
}

@Serializable
data class SocialArcadeProfileInsert(
    @SerialName("user_id") val userId: String,
    val username: String,
    @SerialName("display_name") val displayName: String
)

@Serializable
data class SocialArcadeProfileRow(
    @SerialName("user_id") val userId: String,
    @SerialName("username") val username: String? = null,
    @SerialName("display_name") val displayName: String = "Jugador",
    @SerialName("bio") val bio: String = "",
    @SerialName("avatar_path") val avatarPath: String? = null,
    @SerialName("is_private") val isPrivate: Boolean = false,
    @SerialName("is_verified") val isVerified: Boolean = false
)
