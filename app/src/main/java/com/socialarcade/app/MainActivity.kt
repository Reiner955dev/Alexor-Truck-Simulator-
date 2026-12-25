package com.socialarcade.app

import android.net.Uri
import android.widget.ImageView
import androidx.compose.ui.viewinterop.AndroidView
import androidx.compose.ui.draw.clip
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.ui.graphics.Brush
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import android.os.Bundle
import android.content.Intent
import android.app.Activity
import android.content.pm.ActivityInfo
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.text.input.KeyboardType
import kotlinx.coroutines.launch
import io.github.jan.supabase.auth.status.SessionStatus

private val ArcadeBackground = Color(0xFF080B1E)
private val ArcadeSurface = Color(0xFF141A31)
private val ArcadeSurfaceAlt = Color(0xFF1B2342)
private val ArcadeCyan = Color(0xFF00D8FF)
private val ArcadeMagenta = Color(0xFFFF3CCB)
private val ArcadeText = Color(0xFFF5F7FF)
private val ArcadeMuted = Color(0xFF9AA5C4)
private val ArcadeGold = Color(0xFFFFD34E)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        SocialArcadeBackend.handleDeepLink(intent)
        setContent {
            MaterialTheme(colorScheme = darkColorScheme(
                primary = ArcadeCyan,
                secondary = ArcadeMagenta,
                background = ArcadeBackground,
                surface = ArcadeSurface,
                onBackground = ArcadeText,
                onSurface = ArcadeText
            )) {
                SocialArcadeApp()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        SocialArcadeBackend.handleDeepLink(intent)
    }
}

@Composable
private fun SocialArcadeApp() {
    val scope = rememberCoroutineScope()
    var busy by rememberSaveable { mutableStateOf(false) }
    var stage by rememberSaveable { mutableStateOf("welcome") }
    var email by rememberSaveable { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var displayName by rememberSaveable { mutableStateOf("") }
    var handle by rememberSaveable { mutableStateOf("") }
    var bio by rememberSaveable { mutableStateOf("") }
    var isVerified by rememberSaveable { mutableStateOf(false) }
    var notice by rememberSaveable { mutableStateOf("") }
    var lastLoadedUserId by rememberSaveable { mutableStateOf<String?>(null) }

    suspend fun refreshSignedInAccount() {
        val userId = SocialArcadeBackend.currentUserId() ?: return
        val profile = SocialArcadeBackend.getSocialArcadeProfile(userId)
        if (profile != null) {
            displayName = profile.displayName
            handle = profile.username.orEmpty()
            bio = profile.bio
            isVerified = profile.isVerified
            stage = "app"
        } else {
            stage = "profile"
        }
    }

    LaunchedEffect(Unit) {
        SocialArcadeBackend.sessionStatus.collect { status ->
            when (status) {
                is SessionStatus.Authenticated -> {
                    val userId = SocialArcadeBackend.currentUserId()
                    if (userId != null && (lastLoadedUserId != userId || stage != "app")) {
                        try {
                            refreshSignedInAccount()
                            lastLoadedUserId = userId
                            notice = ""
                        } catch (error: Exception) {
                            notice = error.message ?: "No se pudo cargar tu perfil. Comprueba tu conexión."
                        }
                    }
                }
                is SessionStatus.NotAuthenticated -> {
                    if (status.isSignOut) {
                        lastLoadedUserId = null
                        stage = "welcome"
                    }
                }
                else -> Unit
            }
        }
    }

    val googleSignIn: () -> Unit = {
        scope.launch {
            busy = true
            try {
                SocialArcadeBackend.signInWithGoogle()
                notice = "Completa el acceso con Google. Volverás aquí al terminar."
            } catch (error: Exception) {
                notice = error.message ?: "No se pudo iniciar Google."
            } finally {
                busy = false
            }
        }
    }

    when (stage) {
        "welcome" -> AuthWelcomeScreen(
            notice = notice,
            onGoogle = googleSignIn,
            onEmail = { stage = "email" }
        )
        "email" -> EmailAuthScreen(
            email = email,
            onEmailChange = { email = it.take(254) },
            password = password,
            onPasswordChange = { password = it.take(128) },
            onBack = { stage = "welcome" },
            onContinue = {
                scope.launch {
                    busy = true
                    try {
                        SocialArcadeBackend.signIn(email, password)
                        val userId = SocialArcadeBackend.currentUserId()
                            ?: error("No se pudo recuperar la sesión. Inténtalo de nuevo.")
                        val profile = SocialArcadeBackend.getSocialArcadeProfile(userId)
                        if (profile == null) {
                            stage = "profile"
                        } else {
                            displayName = profile.displayName
                            handle = profile.username.orEmpty()
                            bio = profile.bio
                            isVerified = profile.isVerified
                            stage = "app"
                        }
                        notice = ""
                    } catch (error: Exception) {
                        notice = error.message ?: "No se pudo iniciar sesión."
                    } finally {
                        busy = false
                    }
                }
            },
            onCreate = { stage = "signup" },
            notice = notice
        )
        "signup" -> EmailAuthScreen(
            email = email,
            onEmailChange = { email = it.take(254) },
            password = password,
            onPasswordChange = { password = it.take(128) },
            onBack = { stage = "welcome" },
            onContinue = {
                scope.launch {
                    busy = true
                    displayName = email.substringBefore("@").take(40).ifBlank { "Jugador" }
                    try {
                        SocialArcadeBackend.signUp(email, password, displayName)
                        val userId = SocialArcadeBackend.currentUserId()
                        if (userId != null) {
                            stage = "profile"
                            notice = ""
                        } else {
                            stage = "email"
                            notice = "Te enviamos un correo para confirmar tu cuenta. Al volver podrás elegir tu @usuario."
                        }
                    } catch (error: Exception) {
                        notice = error.message ?: "No se pudo crear la cuenta."
                    } finally {
                        busy = false
                    }
                }
            },
            onCreate = { stage = "profile" },
            notice = notice,
            createAccount = true
        )
        "profile" -> ProfileSetupScreen(
            displayName = displayName,
            onDisplayNameChange = { displayName = it.take(40) },
            handle = handle,
            onHandleChange = { handle = it.lowercase().filter { ch -> ch in 'a'..'z' || ch in '0'..'9' || ch == '_' }.take(20) },
            onBack = { stage = "welcome" },
            onContinue = {
                scope.launch {
                    busy = true
                    try {
                        val userId = SocialArcadeBackend.currentUserId()
                            ?: error("Tu sesión expiró. Inicia sesión de nuevo.")
                        SocialArcadeBackend.saveSocialArcadeProfile(userId, handle, displayName)
                        bio = ""
                        isVerified = false
                        stage = "app"
                        notice = ""
                    } catch (error: Exception) {
                        val message = error.message.orEmpty()
                        notice = if (message.contains("duplicate key", ignoreCase = true) ||
                            message.contains("sa_profiles_username_lower_uidx", ignoreCase = true)
                        ) "Ese @usuario ya está ocupado. Prueba con otro." else {
                            error.message ?: "No se pudo guardar el perfil."
                        }
                    } finally {
                        busy = false
                    }
                }
            },
            notice = notice
        )
        "app" -> MainAppShell(
            displayName = displayName.trim(),
            handle = handle.trim(),
            bio = bio,
            isVerified = isVerified,
            onSaveProfile = { newName, newHandle, newBio ->
                val userId = SocialArcadeBackend.currentUserId()
                    ?: error("Tu sesión expiró. Inicia sesión de nuevo.")
                SocialArcadeBackend.updateSocialArcadeProfile(userId, newHandle, newName, newBio)
                displayName = newName.trim()
                handle = newHandle.trim()
                bio = newBio.take(160)
            },
            onSignOut = {
                scope.launch {
                    try {
                        SocialArcadeBackend.signOut()
                        stage = "welcome"
                        email = ""
                        password = ""
                        displayName = ""
                        handle = ""
                        bio = ""
                        isVerified = false
                        notice = "Has cerrado sesión."
                    } catch (error: Exception) {
                        notice = error.message ?: "No se pudo cerrar sesión."
                    }
                }
            }
        )
        else -> AuthWelcomeScreen(
            notice = notice,
            onGoogle = googleSignIn,
            onEmail = { stage = "email" }
        )
    }
}

@Composable
private fun AuthWelcomeScreen(notice: String, onGoogle: () -> Unit, onEmail: () -> Unit) {
    Column(
        modifier = Modifier.fillMaxSize().background(ArcadeBackground).padding(horizontal = 26.dp, vertical = 34.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Image(painter = painterResource(id = R.drawable.ic_launcher_foreground), contentDescription = "Social Arcade", modifier = Modifier.size(92.dp))
        Spacer(Modifier.height(18.dp))
        Text("SOCIAL ARCADE", color = ArcadeText, fontSize = 27.sp, fontWeight = FontWeight.Black, letterSpacing = 1.sp)
        Text("PLAY. SHARE. CONNECT.", color = ArcadeCyan, fontSize = 11.sp, fontWeight = FontWeight.Bold, letterSpacing = 2.sp)
        Spacer(Modifier.height(38.dp))
        Text("Tu mundo gamer empieza aquí", color = ArcadeText, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Text("Entra para descubrir vídeos, comunidades y creadores.", color = ArcadeMuted, fontSize = 13.sp, lineHeight = 20.sp)
        Spacer(Modifier.height(28.dp))
        Button(onClick = onGoogle, modifier = Modifier.fillMaxWidth().height(54.dp), colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Color(0xFF172033)), shape = RoundedCornerShape(14.dp)) {
            Text("G  Continuar con Google", fontWeight = FontWeight.Bold)
        }
        if (notice.isNotBlank()) {
            Spacer(Modifier.height(10.dp))
            Surface(color = ArcadeSurfaceAlt, shape = RoundedCornerShape(12.dp), modifier = Modifier.fillMaxWidth()) {
                Text(notice, color = ArcadeMuted, fontSize = 11.sp, lineHeight = 16.sp, modifier = Modifier.padding(12.dp))
            }
        }
        Spacer(Modifier.height(12.dp))
        Button(onClick = onEmail, modifier = Modifier.fillMaxWidth().height(54.dp), colors = ButtonDefaults.buttonColors(containerColor = ArcadeSurfaceAlt, contentColor = ArcadeText), shape = RoundedCornerShape(14.dp)) {
            Text("Iniciar sesión con correo", fontWeight = FontWeight.Bold)
        }
        Spacer(Modifier.height(18.dp))
        Text("Al continuar, aceptas las normas de la comunidad y la política de privacidad.", color = ArcadeMuted, fontSize = 10.sp, lineHeight = 15.sp)
    }
}

@Composable
private fun EmailAuthScreen(
    email: String, onEmailChange: (String) -> Unit,
    password: String, onPasswordChange: (String) -> Unit,
    onBack: () -> Unit, onContinue: () -> Unit, onCreate: () -> Unit, notice: String,
    createAccount: Boolean = false
) {
    Column(modifier = Modifier.fillMaxSize().background(ArcadeBackground).padding(24.dp), verticalArrangement = Arrangement.Center) {
        Text("‹  Volver", color = ArcadeCyan, modifier = Modifier.clickable(onClick = onBack).padding(bottom = 28.dp))
        Text(if (createAccount) "Crea tu cuenta" else "Accede a tu cuenta", color = ArcadeText, fontSize = 26.sp, fontWeight = FontWeight.Bold)
        Text(if (createAccount) "Prepara tu acceso para Social Arcade." else "Usa tu correo y contraseña.", color = ArcadeMuted, fontSize = 13.sp)
        Spacer(Modifier.height(24.dp))
        ArcadeInput(value = email, onValueChange = onEmailChange, hint = "Correo electrónico")
        Spacer(Modifier.height(12.dp))
        ArcadeInput(value = password, onValueChange = onPasswordChange, hint = "Contraseña", visualTransformation = PasswordVisualTransformation(), keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password))
        Spacer(Modifier.height(18.dp))
        Button(onClick = onContinue, enabled = android.util.Patterns.EMAIL_ADDRESS.matcher(email.trim()).matches() && password.length in 8..128, modifier = Modifier.fillMaxWidth().height(52.dp), colors = ButtonDefaults.buttonColors(containerColor = ArcadeCyan, contentColor = ArcadeBackground), shape = RoundedCornerShape(14.dp)) {
            Text(if (createAccount) "Crear cuenta" else "Iniciar sesión", fontWeight = FontWeight.Bold)
        }
        if (!createAccount) Text("¿Primera vez aquí? Crear cuenta", color = ArcadeCyan, modifier = Modifier.align(Alignment.CenterHorizontally).clickable(onClick = onCreate).padding(16.dp))
        if (notice.isNotBlank()) Text(notice, color = ArcadeMuted, fontSize = 11.sp, lineHeight = 16.sp)
    }
}

@Composable
private fun ProfileSetupScreen(
    displayName: String, onDisplayNameChange: (String) -> Unit,
    handle: String, onHandleChange: (String) -> Unit,
    onBack: () -> Unit, onContinue: () -> Unit, notice: String
) {
    Column(modifier = Modifier.fillMaxSize().background(ArcadeBackground).padding(24.dp), verticalArrangement = Arrangement.Center) {
        Text("‹  Volver", color = ArcadeCyan, modifier = Modifier.clickable(onClick = onBack).padding(bottom = 24.dp))
        Text("Crea tu identidad", color = ArcadeText, fontSize = 26.sp, fontWeight = FontWeight.Bold)
        Text("Elige cómo te verá la comunidad.", color = ArcadeMuted, fontSize = 13.sp)
        Spacer(Modifier.height(24.dp))
        ArcadeInput(value = displayName, onValueChange = onDisplayNameChange, hint = "Nombre visible")
        Spacer(Modifier.height(12.dp))
        Surface(color = ArcadeSurface, shape = RoundedCornerShape(13.dp), modifier = Modifier.fillMaxWidth()) {
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(horizontal = 14.dp, vertical = 16.dp)) {
                Text("@", color = ArcadeCyan, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                BasicTextField(value = handle, onValueChange = onHandleChange, singleLine = true, modifier = Modifier.fillMaxWidth(), textStyle = MaterialTheme.typography.bodyLarge.copy(color = ArcadeText), decorationBox = { inner -> Box { if (handle.isEmpty()) Text("tu_usuario", color = ArcadeMuted); inner() } })
            }
        }
        Text("Tu @usuario debe tener entre 3 y 20 caracteres. Comprobaremos que esté disponible antes de guardarlo.", color = ArcadeMuted, fontSize = 11.sp, lineHeight = 16.sp, modifier = Modifier.padding(top = 10.dp))
        Spacer(Modifier.height(20.dp))
        Button(onClick = onContinue, enabled = displayName.trim().length in 2..40 && handle.length in 3..20, modifier = Modifier.fillMaxWidth().height(52.dp), colors = ButtonDefaults.buttonColors(containerColor = ArcadeCyan, contentColor = ArcadeBackground), shape = RoundedCornerShape(14.dp)) {
            Text("Guardar perfil y entrar", fontWeight = FontWeight.Bold)
        }
        if (notice.isNotBlank()) Text(notice, color = ArcadeMuted, fontSize = 11.sp, modifier = Modifier.padding(top = 12.dp))
    }
}

@Composable
private fun ArcadeInput(value: String, onValueChange: (String) -> Unit, hint: String, visualTransformation: androidx.compose.ui.text.input.VisualTransformation = androidx.compose.ui.text.input.VisualTransformation.None, keyboardOptions: KeyboardOptions = KeyboardOptions.Default) {
    Surface(color = ArcadeSurface, shape = RoundedCornerShape(13.dp), modifier = Modifier.fillMaxWidth()) {
        Box(modifier = Modifier.padding(horizontal = 14.dp, vertical = 17.dp)) {
            if (value.isEmpty()) Text(hint, color = ArcadeMuted, fontSize = 14.sp)
            BasicTextField(value = value, onValueChange = onValueChange, singleLine = true, visualTransformation = visualTransformation, keyboardOptions = keyboardOptions, modifier = Modifier.fillMaxWidth(), textStyle = MaterialTheme.typography.bodyMedium.copy(color = ArcadeText))
        }
    }
}

@Composable
private fun MainAppShell(displayName: String, handle: String, bio: String, isVerified: Boolean, onSaveProfile: suspend (String, String, String) -> Unit, onSignOut: () -> Unit) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val activity = context as? Activity
    var selectedTab by rememberSaveable { mutableIntStateOf(0) }
    val tabs = listOf("Inicio", "Explorar", "Crear", "Directos", "Perfil")
    val symbols = listOf("⌂", "⌕", "+", "◉", "●")
    BackHandler(enabled = selectedTab == 5 || selectedTab == 6) { selectedTab = 4 }

    Scaffold(
        containerColor = ArcadeBackground,
        bottomBar = {
            if (selectedTab != 7 && selectedTab != 5 && selectedTab != 6) {
                NavigationBar(containerColor = ArcadeSurface) {
                    tabs.forEachIndexed { index, label ->
                        NavigationBarItem(
                            selected = selectedTab == index,
                            onClick = {
                                selectedTab = index
                                activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
                            },
                            icon = { Text(symbols[index], fontSize = 21.sp, fontWeight = FontWeight.Bold) },
                            label = { Text(label, fontSize = 10.sp) }
                        )
                    }
                }
            }
        }
    ) { padding ->
        if (selectedTab == 7) {
            Box(
                modifier = Modifier.fillMaxSize().background(ArcadeBackground).padding(padding)
            ) {
                LiveScreen(onExit = {
                    selectedTab = 3
                    activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
                })
            }
        } else {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .background(ArcadeBackground)
                    .padding(padding)
                    .padding(horizontal = 18.dp, vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                BrandHeader()
                when (selectedTab) {
                    0 -> HomeScreen()
                    1 -> ExploreScreen()
                    2 -> CreateScreen()
                    3 -> LiveDirectoryScreen(onCreateLive = {
                        selectedTab = 7
                        activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
                    })
                    4 -> ProfileScreen(displayName = displayName, handle = handle, profileBio = bio, isVerified = isVerified, onSaveProfile = onSaveProfile, onSignOut = onSignOut, onStudio = { selectedTab = 5 }, onSettings = { selectedTab = 6 }, onLive = {
                        selectedTab = 7
                        activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
                    })
                    5 -> CreatorStudioScreen(onBack = { selectedTab = 4 }, onLive = {
                        selectedTab = 7
                        activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
                    })
                    6 -> SettingsScreen(onBack = { selectedTab = 4 })
                }
            }
        }
    }
}

@Composable
private fun BrandHeader() {
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(9.dp)) {
            Image(
                painter = painterResource(id = R.drawable.ic_launcher_foreground),
                contentDescription = "Social Arcade logo",
                modifier = Modifier.size(42.dp)
            )
            Column {
                Text("SOCIAL ARCADE", color = ArcadeText, fontSize = 19.sp, fontWeight = FontWeight.Black)
                Text("PLAY. SHARE. CONNECT.", color = ArcadeCyan, fontSize = 8.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.8.sp)
            }
        }
        Surface(shape = RoundedCornerShape(50), color = ArcadeSurfaceAlt) {
            Text("◈  Coin  0", modifier = Modifier.padding(horizontal = 12.dp, vertical = 9.dp), color = ArcadeGold, fontWeight = FontWeight.Bold, fontSize = 12.sp)
        }
    }
}

@Composable
private fun HomeScreen() {
    var feedMode by remember { mutableIntStateOf(0) }
    Row(horizontalArrangement = Arrangement.spacedBy(18.dp), modifier = Modifier.padding(start = 4.dp)) {
        listOf("Para ti", "Siguiendo").forEachIndexed { index, label ->
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    label,
                    color = if (feedMode == index) ArcadeText else ArcadeMuted,
                    fontWeight = if (feedMode == index) FontWeight.Bold else FontWeight.Normal,
                    modifier = Modifier.clickable { feedMode = index }
                )
                if (feedMode == index) Spacer(Modifier.padding(top = 4.dp).width(30.dp).height(2.dp).background(ArcadeCyan))
            }
        }
    }
    EmptyState(
        symbol = "▶",
        title = if (feedMode == 0) "Tu feed empieza aquí" else "Aún no sigues creadores",
        message = if (feedMode == 0)
            "Los vídeos públicos de la comunidad aparecerán aquí en formato vertical."
        else
            "Cuando sigas a tus creadores favoritos, sus publicaciones aparecerán en esta sección."
    )
}

@Composable
private fun ExploreScreen() {
    var query by remember { mutableStateOf("") }
    val categories = listOf("Roblox", "Minecraft", "Acción", "Aventura", "Simulación", "Estrategia", "Indie", "Directos")
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Text("Explorar", color = ArcadeText, fontSize = 25.sp, fontWeight = FontWeight.Bold)
        Surface(color = ArcadeSurface, shape = RoundedCornerShape(14.dp), modifier = Modifier.fillMaxWidth()) {
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(horizontal = 14.dp, vertical = 13.dp)) {
                Text("⌕", color = ArcadeCyan, fontSize = 20.sp)
                Spacer(Modifier.width(10.dp))
                BasicTextField(
                    value = query,
                    onValueChange = { query = it },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth(),
                    textStyle = MaterialTheme.typography.bodyMedium.copy(color = ArcadeText),
                    decorationBox = { inner ->
                        Box {
                            if (query.isEmpty()) Text("Buscar juegos, creadores y comunidades", color = ArcadeMuted, fontSize = 13.sp)
                            inner()
                        }
                    }
                )
            }
        }
        Text("Categorías de juegos", color = ArcadeText, fontSize = 17.sp, fontWeight = FontWeight.Bold)
        categories.filter { it.contains(query, ignoreCase = true) }.chunked(2).forEach { pair ->
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                pair.forEach { category ->
                    Card(
                        colors = CardDefaults.cardColors(containerColor = ArcadeSurfaceAlt),
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier.weight(1f).clickable { query = category }
                    ) {
                        Text(category, color = ArcadeText, fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(16.dp))
                    }
                }
                if (pair.size == 1) Spacer(Modifier.weight(1f))
            }
        }
        Text("Todavía no hay publicaciones. Las recomendaciones aparecerán cuando existan contenidos públicos reales.", color = ArcadeMuted, fontSize = 12.sp, lineHeight = 18.sp)
    }
}

@Composable
private fun CreateScreen() {
    var selectedTool by rememberSaveable { mutableStateOf("Cámara") }
    var captureMode by rememberSaveable { mutableStateOf("FOTO") }
    var flashEnabled by rememberSaveable { mutableStateOf(false) }
    var gridEnabled by rememberSaveable { mutableStateOf(false) }
    var timerEnabled by rememberSaveable { mutableStateOf(false) }
    var cameraFacing by rememberSaveable { mutableStateOf("Frontal") }
    var selectedEffect by rememberSaveable { mutableStateOf("Normal") }
    var selectedMedia by rememberSaveable { mutableStateOf<String?>(null) }
    var caption by rememberSaveable { mutableStateOf("") }
    var selectedTags by remember { mutableStateOf(setOf<String>()) }
    var publishNotice by rememberSaveable { mutableStateOf("") }
    val context = androidx.compose.ui.platform.LocalContext.current
    val launcher = androidx.activity.compose.rememberLauncherForActivityResult(
        contract = androidx.activity.result.contract.ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            try {
                context.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (_: SecurityException) {
                // Some document providers grant temporary access only.
            }
            selectedMedia = uri.toString()
            selectedTool = "Galería"
        }
    }

    Column(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column {
                Text("Crear", color = ArcadeText, fontSize = 25.sp, fontWeight = FontWeight.Bold)
                Text("Captura y comparte tu momento gamer", color = ArcadeMuted, fontSize = 12.sp)
            }
            Surface(color = ArcadeSurfaceAlt, shape = RoundedCornerShape(50)) {
                Text("Borradores", color = ArcadeCyan, fontSize = 11.sp, modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp))
            }
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            listOf("Cámara", "Galería", "Efectos").forEach { tool ->
                val active = selectedTool == tool
                Surface(
                    color = if (active) ArcadeCyan.copy(alpha = 0.16f) else ArcadeSurface,
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier.weight(1f).clickable {
                        selectedTool = tool
                        if (tool == "Galería") launcher.launch(arrayOf("image/*", "video/*"))
                    }
                ) {
                    Column(
                        modifier = Modifier.padding(vertical = 11.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(
                            when (tool) { "Cámara" -> "◎"; "Galería" -> "▧"; else -> "✦" },
                            color = if (active) ArcadeCyan else ArcadeMuted,
                            fontSize = 20.sp
                        )
                        Text(tool, color = if (active) ArcadeText else ArcadeMuted, fontSize = 11.sp, fontWeight = FontWeight.SemiBold)
                    }
                }
            }
        }

        if (selectedTool == "Efectos") {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("Elige un estilo", color = ArcadeText, fontWeight = FontWeight.Bold)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                    listOf("Normal", "Gaming", "Neón", "Vintage").forEach { effect ->
                        Surface(
                            color = if (selectedEffect == effect) ArcadeCyan.copy(alpha = 0.18f) else ArcadeSurface,
                            shape = RoundedCornerShape(10.dp),
                            modifier = Modifier.weight(1f).clickable { selectedEffect = effect }
                        ) {
                            Text(effect, color = if (selectedEffect == effect) ArcadeCyan else ArcadeMuted, fontSize = 10.sp, modifier = Modifier.padding(vertical = 12.dp), textAlign = androidx.compose.ui.text.style.TextAlign.Center)
                        }
                    }
                }
                Text("Los efectos visuales se aplicarán al editor cuando conectemos el procesamiento multimedia.", color = ArcadeMuted, fontSize = 11.sp, lineHeight = 16.sp)
            }
        }

        Box(
            modifier = Modifier.fillMaxWidth().weight(1f).background(Color(0xFF050817), RoundedCornerShape(22.dp)),
            contentAlignment = Alignment.Center
        ) {
            if (selectedMedia != null) {
                Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("✓", color = ArcadeCyan, fontSize = 38.sp)
                    Text("Contenido seleccionado", color = ArcadeText, fontWeight = FontWeight.Bold)
                    Text("Listo para continuar al editor", color = ArcadeMuted, fontSize = 12.sp)
                    TextButtonLike("Cambiar archivo") { launcher.launch(arrayOf("image/*", "video/*")) }
                }
            } else {
                Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Box(
                        modifier = Modifier.size(76.dp).background(ArcadeSurfaceAlt, RoundedCornerShape(24.dp)),
                        contentAlignment = Alignment.Center
                    ) { Text("◎", color = ArcadeCyan, fontSize = 38.sp) }
                    Text("Vista previa de cámara", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 18.sp)
                    Text("La vista real necesita integrar CameraX y permisos del dispositivo.", color = ArcadeMuted, fontSize = 12.sp, lineHeight = 18.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center, modifier = Modifier.padding(horizontal = 28.dp))
                }
            }
            Surface(
                color = Color.Black.copy(alpha = 0.48f),
                shape = RoundedCornerShape(50),
                modifier = Modifier.align(Alignment.TopCenter).padding(top = 12.dp)
            ) {
                Text("●  SOCIAL ARCADE CAMERA", color = ArcadeText, fontSize = 9.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp, modifier = Modifier.padding(horizontal = 12.dp, vertical = 7.dp))
            }
            Column(Modifier.align(Alignment.TopEnd).padding(top = 12.dp, end = 9.dp), verticalArrangement = Arrangement.spacedBy(8.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                listOf("Flash", "Temporizador", "Cuadrícula", "Formato", "Giro").forEach { tool ->
                    val active = when (tool) { "Flash" -> flashEnabled; "Temporizador" -> timerEnabled; "Cuadrícula" -> gridEnabled; else -> false }
                    Surface(color = Color.Black.copy(alpha = 0.55f), shape = RoundedCornerShape(9.dp), modifier = Modifier.clickable {
                        when (tool) {
                            "Flash" -> flashEnabled = !flashEnabled
                            "Temporizador" -> timerEnabled = !timerEnabled
                            "Cuadrícula" -> gridEnabled = !gridEnabled
                            "Giro" -> cameraFacing = if (cameraFacing == "Frontal") "Trasera" else "Frontal"
                            else -> publishNotice = "Formato vertical 9:16 seleccionado."
                        }
                    }) {
                        Text(when (tool) { "Flash" -> if (flashEnabled) "⚡ ON" else "⚡"; "Temporizador" -> if (timerEnabled) "◷ ON" else "◷"; "Cuadrícula" -> if (gridEnabled) "▦ ON" else "▦"; "Formato" -> "9:16"; else -> "↻" }, color = if (active) ArcadeCyan else Color.White, fontSize = 10.sp, modifier = Modifier.padding(horizontal = 8.dp, vertical = 7.dp))
                    }
                }
                Text(cameraFacing, color = Color.White, fontSize = 8.sp)
            }
            if (gridEnabled) {
                Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.SpaceEvenly) {
                    repeat(2) { Spacer(Modifier.fillMaxWidth().height(1.dp).background(Color.White.copy(alpha = 0.35f))) }
                }
            }
        }

        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly, verticalAlignment = Alignment.CenterVertically) {
            listOf("10 min", "60 s", "15 s", "FOTO", "TEXTO").forEach { mode ->
                val active = captureMode == mode
                Text(mode, color = if (active) ArcadeCyan else ArcadeMuted, fontSize = 10.sp, fontWeight = if (active) FontWeight.Bold else FontWeight.Normal, modifier = Modifier.clickable { captureMode = mode }.padding(horizontal = 5.dp, vertical = 7.dp))
            }
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceEvenly,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.clickable { launcher.launch(arrayOf("image/*", "video/*")) }) {
                Text("▧", color = ArcadeCyan, fontSize = 23.sp)
                Text("Fotos", color = ArcadeMuted, fontSize = 10.sp)
            }
            Box(
                modifier = Modifier.size(68.dp).background(ArcadeCyan, RoundedCornerShape(50)).padding(5.dp).background(ArcadeBackground, RoundedCornerShape(50)),
                contentAlignment = Alignment.Center
            ) {
                Box(Modifier.size(48.dp).background(ArcadeCyan, RoundedCornerShape(50)))
            }
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.clickable { selectedTool = "Efectos" }) {
                Text("✦", color = ArcadeMagenta, fontSize = 23.sp)
                Text("Efectos", color = ArcadeMuted, fontSize = 10.sp)
            }
        }

        Text(
            "Vídeos verticales · Fotos · Publicaciones",
            color = ArcadeMuted,
            fontSize = 10.sp,
            modifier = Modifier.fillMaxWidth(),
            textAlign = androidx.compose.ui.text.style.TextAlign.Center
        )

        if (selectedMedia != null) {
            Text("Detalles de publicación", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 13.sp)
            Surface(color = ArcadeSurface, shape = RoundedCornerShape(12.dp), modifier = Modifier.fillMaxWidth()) {
                BasicTextField(value = caption, onValueChange = { caption = it }, modifier = Modifier.fillMaxWidth().padding(12.dp), textStyle = MaterialTheme.typography.bodySmall.copy(color = ArcadeText), decorationBox = { inner ->
                    Box { if (caption.isEmpty()) Text("Escribe una descripción...", color = ArcadeMuted, fontSize = 12.sp); inner() }
                })
            }
            Text("Hashtags (" + selectedTags.size + "/7)", color = ArcadeMuted, fontSize = 11.sp)
            val tagOptions = listOf("#Gaming", "#Roblox", "#Minecraft", "#Gamer", "#Gameplay", "#SocialArcade", "#Videojuegos")
            tagOptions.chunked(4).forEach { rowTags ->
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.fillMaxWidth()) {
                    rowTags.forEach { tag ->
                        val chosen = selectedTags.contains(tag)
                        Surface(color = if (chosen) ArcadeCyan.copy(alpha = 0.18f) else ArcadeSurface, shape = RoundedCornerShape(9.dp), modifier = Modifier.weight(1f).clickable {
                            selectedTags = if (chosen) selectedTags - tag else if (selectedTags.size < 7) selectedTags + tag else selectedTags
                        }) {
                            Text(tag, color = if (chosen) ArcadeCyan else ArcadeMuted, fontSize = 9.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center, modifier = Modifier.padding(vertical = 9.dp))
                        }
                    }
                    repeat(4 - rowTags.size) { Spacer(Modifier.weight(1f)) }
                }
            }
            Button(onClick = { publishNotice = "Borrador preparado. La publicación real se activará al conectar el almacenamiento y la API." }, modifier = Modifier.fillMaxWidth(), colors = ButtonDefaults.buttonColors(containerColor = ArcadeCyan, contentColor = ArcadeBackground)) {
                Text("Continuar a publicar")
            }
            if (publishNotice.isNotBlank()) Text(publishNotice, color = ArcadeMuted, fontSize = 10.sp)
        }
    }
}

@Composable
private fun TextButtonLike(label: String, onClick: () -> Unit) {
    Text(label, color = ArcadeCyan, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.clickable(onClick = onClick).padding(8.dp))
}

@Composable
private fun LiveScreen(onExit: () -> Unit) {
    BackHandler { onExit() }
    var title by rememberSaveable { mutableStateOf("") }
    var mode by rememberSaveable { mutableStateOf("Gaming") }
    var game by rememberSaveable { mutableStateOf("Roblox") }
    var showTools by rememberSaveable { mutableStateOf(false) }
    var showModerators by rememberSaveable { mutableStateOf(false) }
    var moderator by rememberSaveable { mutableStateOf("") }
    var notice by rememberSaveable { mutableStateOf("") }
    var points by rememberSaveable { mutableIntStateOf(0) }
    var enabledTools by rememberSaveable { mutableStateOf(setOf("Chat", "Reacciones", "Contador TAP")) }
    val games = listOf("Roblox", "Minecraft", "Free Fire", "Fortnite", "Brawl Stars", "Among Us")
    val tools = listOf("Chat", "Reacciones", "Contador TAP", "Encuestas", "Preguntas", "Meta de audiencia", "Alertas", "Moderadores", "Bloquear usuarios", "Filtro de palabras", "Modo lento", "Invitar participante", "Compartir pantalla")
    Row(Modifier.fillMaxSize().background(ArcadeBackground).padding(10.dp), horizontalArrangement = Arrangement.spacedBy(9.dp)) {
        Column(Modifier.weight(2.1f).fillMaxSize(), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Column {
                    Text("SOCIAL ARCADE LIVE STUDIO", color = ArcadeCyan, fontSize = 10.sp, fontWeight = FontWeight.Black)
                    Text("Prepara tu transmisión", color = ArcadeText, fontSize = 17.sp, fontWeight = FontWeight.Bold)
                }
                Text("‹ Salir", color = ArcadeText, modifier = Modifier.clickable(onClick = onExit).padding(7.dp))
            }
            Row(horizontalArrangement = Arrangement.spacedBy(5.dp), modifier = Modifier.fillMaxWidth()) {
                listOf("Gaming", "Cámara", "Charlando").forEach { item ->
                    Surface(color = if (mode == item) ArcadeCyan.copy(alpha = 0.18f) else ArcadeSurface, shape = RoundedCornerShape(9.dp), modifier = Modifier.weight(1f).clickable { mode = item }) {
                        Text(item, color = if (mode == item) ArcadeCyan else ArcadeMuted, fontSize = 10.sp, fontWeight = FontWeight.Bold, textAlign = androidx.compose.ui.text.style.TextAlign.Center, modifier = Modifier.padding(vertical = 9.dp))
                    }
                }
            }
            Surface(color = ArcadeSurface, shape = RoundedCornerShape(9.dp), modifier = Modifier.fillMaxWidth()) {
                BasicTextField(value = title, onValueChange = { title = it.take(80) }, singleLine = true, modifier = Modifier.padding(11.dp).fillMaxWidth(), textStyle = MaterialTheme.typography.bodySmall.copy(color = ArcadeText), decorationBox = { inner -> Box { if (title.isBlank()) Text("Título de tu directo", color = ArcadeMuted, fontSize = 10.sp); inner() } })
            }
            if (mode == "Gaming") {
                Text("CATÁLOGO DE JUEGOS", color = ArcadeText, fontSize = 10.sp, fontWeight = FontWeight.Bold)
                games.chunked(3).forEach { group ->
                    Row(horizontalArrangement = Arrangement.spacedBy(5.dp), modifier = Modifier.fillMaxWidth()) {
                        group.forEach { item ->
                            Surface(color = if (game == item) ArcadeCyan.copy(alpha = 0.2f) else ArcadeSurfaceAlt, shape = RoundedCornerShape(8.dp), modifier = Modifier.weight(1f).clickable { game = item }) {
                                Column(Modifier.padding(vertical = 7.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                                    Text(when (item) { "Roblox" -> "▣"; "Minecraft" -> "▦"; "Free Fire" -> "🔥"; "Fortnite" -> "◈"; "Brawl Stars" -> "★"; else -> "●" }, color = ArcadeCyan, fontSize = 17.sp)
                                    Text(item, color = ArcadeText, fontSize = 8.sp)
                                }
                            }
                        }
                    }
                }
                Text("Portada oficial del juego: pendiente de conectar el catálogo de imágenes.", color = ArcadeMuted, fontSize = 8.sp)
            } else {
                Text(if (mode == "Cámara") "Modo cámara: transmisión desde el dispositivo." else "Modo charlando: conversación con la comunidad.", color = ArcadeMuted, fontSize = 10.sp)
            }
            Box(Modifier.weight(1f).fillMaxWidth().background(Color.Black, RoundedCornerShape(13.dp)), contentAlignment = Alignment.Center) {
                Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(if (mode == "Gaming") "▣" else "◎", color = ArcadeMagenta, fontSize = 36.sp)
                    Text(if (mode == "Gaming") "Captura del juego" else if (mode == "Cámara") "Vista previa de cámara" else "Modo charlando", color = ArcadeText, fontWeight = FontWeight.Bold)
                    Text("La vista real necesita integrar captura y streaming.", color = ArcadeMuted, fontSize = 9.sp)
                }
                Surface(color = Color.Black.copy(alpha = 0.7f), shape = RoundedCornerShape(40.dp), modifier = Modifier.align(Alignment.TopStart).padding(8.dp)) { Text("● PREPARACIÓN", color = ArcadeMagenta, fontSize = 8.sp, modifier = Modifier.padding(7.dp)) }
                Surface(color = Color.Black.copy(alpha = 0.7f), shape = RoundedCornerShape(40.dp), modifier = Modifier.align(Alignment.TopEnd).padding(8.dp)) { Text("♥ " + points + " TAP  ◈ 0 COINS", color = ArcadeGold, fontSize = 8.sp, modifier = Modifier.padding(7.dp)) }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(5.dp), modifier = Modifier.fillMaxWidth()) {
                Button(onClick = { showTools = !showTools }, modifier = Modifier.weight(1f), colors = ButtonDefaults.buttonColors(containerColor = ArcadeSurfaceAlt, contentColor = ArcadeText)) { Text("Herramientas", fontSize = 9.sp) }
                Button(onClick = { showModerators = !showModerators }, modifier = Modifier.weight(1f), colors = ButtonDefaults.buttonColors(containerColor = ArcadeSurfaceAlt, contentColor = ArcadeText)) { Text("Moderadores", fontSize = 9.sp) }
                Button(onClick = { notice = if (title.isBlank()) "Escribe un título para el directo." else "Configuración lista. Para emitir en tiempo real falta integrar el motor de streaming y el servidor." }, modifier = Modifier.weight(1.2f), colors = ButtonDefaults.buttonColors(containerColor = ArcadeMagenta, contentColor = Color.White)) { Text("Iniciar LIVE", fontSize = 9.sp) }
            }
            if (showTools) {
                Text("AÑADIR HERRAMIENTAS", color = ArcadeText, fontSize = 9.sp, fontWeight = FontWeight.Bold)
                tools.chunked(4).forEach { group ->
                    Row(horizontalArrangement = Arrangement.spacedBy(3.dp), modifier = Modifier.fillMaxWidth()) {
                        group.forEach { item ->
                            val active = enabledTools.contains(item)
                            Surface(color = if (active) ArcadeCyan.copy(alpha = 0.16f) else ArcadeSurface, shape = RoundedCornerShape(6.dp), modifier = Modifier.weight(1f).clickable { enabledTools = if (active) enabledTools - item else enabledTools + item }) {
                                Text((if (active) "✓ " else "+ ") + item, color = if (active) ArcadeCyan else ArcadeMuted, fontSize = 7.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center, modifier = Modifier.padding(vertical = 6.dp, horizontal = 1.dp))
                            }
                        }
                        repeat(4 - group.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
            }
            if (showModerators) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                    Surface(color = ArcadeSurface, shape = RoundedCornerShape(7.dp), modifier = Modifier.weight(1f)) {
                        BasicTextField(value = moderator, onValueChange = { moderator = it.take(24) }, singleLine = true, modifier = Modifier.padding(8.dp), textStyle = MaterialTheme.typography.bodySmall.copy(color = ArcadeText), decorationBox = { inner -> Box { if (moderator.isBlank()) Text("@usuario moderador", color = ArcadeMuted, fontSize = 8.sp); inner() } })
                    }
                    Text("Añadir", color = ArcadeCyan, fontSize = 9.sp, modifier = Modifier.clickable { notice = if (moderator.isBlank()) "Escribe un usuario." else "Invitación de moderador preparada para @" + moderator + ". La asignación real necesita backend." })
                }
            }
            if (notice.isNotBlank()) Text(notice, color = ArcadeGold, fontSize = 8.sp, lineHeight = 11.sp)
        }
        Column(Modifier.weight(0.9f).fillMaxSize().background(ArcadeSurface, RoundedCornerShape(13.dp)).padding(8.dp), verticalArrangement = Arrangement.spacedBy(7.dp)) {
            Text("CHAT EN VIVO", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 11.sp)
            Box(Modifier.weight(1f).fillMaxWidth().background(ArcadeBackground, RoundedCornerShape(8.dp)), contentAlignment = Alignment.Center) { Text("Los mensajes aparecerán al conectar el chat en tiempo real.", color = ArcadeMuted, fontSize = 8.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center, modifier = Modifier.padding(7.dp)) }
            Button(onClick = { points++ }, modifier = Modifier.fillMaxWidth(), colors = ButtonDefaults.buttonColors(containerColor = ArcadeMagenta, contentColor = Color.White)) { Text("♥ TAP TAP", fontSize = 9.sp) }
            Text("Reacciones y chat sincronizados al conectar el backend.", color = ArcadeMuted, fontSize = 8.sp)
        }
    }
}


@Composable
private fun LiveDirectoryScreen(onCreateLive: () -> Unit) {
    var category by rememberSaveable { mutableStateOf("Todos") }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text("DIRECTOS", color = ArcadeCyan, fontSize = 10.sp, fontWeight = FontWeight.Black, letterSpacing = 1.5.sp)
                Text("Descubre quién está en LIVE", color = ArcadeText, fontSize = 22.sp, fontWeight = FontWeight.Bold)
            }
            Button(onClick = onCreateLive, colors = ButtonDefaults.buttonColors(containerColor = ArcadeMagenta, contentColor = Color.White)) { Text("＋ Crear LIVE", fontSize = 10.sp) }
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            listOf("Todos", "Gaming", "Cámara", "Charlando").forEach { item ->
                val active = category == item
                Surface(color = if (active) ArcadeCyan.copy(alpha = 0.18f) else ArcadeSurface, shape = RoundedCornerShape(20.dp), modifier = Modifier.weight(1f).clickable { category = item }) {
                    Text(item, color = if (active) ArcadeCyan else ArcadeMuted, fontSize = 9.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center, modifier = Modifier.padding(vertical = 9.dp))
                }
            }
        }
        Surface(color = ArcadeSurface, shape = RoundedCornerShape(16.dp), modifier = Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("◉", color = ArcadeMagenta, fontSize = 38.sp)
                Text("Aún no hay directos para mostrar", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                Text("Cuando el servicio LIVE esté conectado, aquí aparecerán las transmisiones con portada, creador, título, categoría y juego.", color = ArcadeMuted, fontSize = 11.sp, lineHeight = 16.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center)
            }
        }
        Text("CATEGORÍAS", color = ArcadeMuted, fontSize = 10.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp)
        listOf(
            Triple("Gaming", "Partidas en directo, con nombre del juego y portada.", "▣"),
            Triple("Cámara", "Creadores compartiendo desde su cámara.", "◎"),
            Triple("Charlando", "Conversaciones y comunidades en vivo.", "◌")
        ).forEach { item ->
            Surface(color = ArcadeSurface, shape = RoundedCornerShape(13.dp), modifier = Modifier.fillMaxWidth().clickable { category = item.first }) {
                Row(Modifier.padding(13.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text(item.third, color = ArcadeCyan, fontSize = 24.sp)
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                        Text(item.first, color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                        Text(item.second, color = ArcadeMuted, fontSize = 10.sp)
                    }
                    Text("›", color = ArcadeCyan, fontSize = 22.sp)
                }
            }
        }
    }
}

@Composable
private fun ProfileScreen(displayName: String, handle: String, profileBio: String, isVerified: Boolean, onSaveProfile: suspend (String, String, String) -> Unit, onSignOut: () -> Unit, onStudio: () -> Unit, onSettings: () -> Unit, onLive: () -> Unit) {
    var menuExpanded by remember { mutableStateOf(false) }
    var section by rememberSaveable { mutableStateOf("Publicaciones") }
    var localName by rememberSaveable { mutableStateOf(displayName) }
    var localHandle by rememberSaveable { mutableStateOf(handle) }
    var bio by rememberSaveable { mutableStateOf(profileBio) }
    var saveNotice by rememberSaveable { mutableStateOf("") }
    val scope = rememberCoroutineScope()
    var editing by rememberSaveable { mutableStateOf(false) }
    var avatarUri by rememberSaveable { mutableStateOf<String?>(null) }
    var coverUri by rememberSaveable { mutableStateOf<String?>(null) }
    val context = androidx.compose.ui.platform.LocalContext.current
    val avatarPicker = androidx.activity.compose.rememberLauncherForActivityResult(
        androidx.activity.result.contract.ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            try { context.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION) } catch (_: SecurityException) { }
            avatarUri = uri.toString()
        }
    }
    val coverPicker = androidx.activity.compose.rememberLauncherForActivityResult(
        androidx.activity.result.contract.ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            try { context.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION) } catch (_: SecurityException) { }
            coverUri = uri.toString()
        }
    }

    Column(
        modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text("PERFIL DE CREADOR", color = ArcadeMuted, fontSize = 10.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.5.sp)
            Box {
                Text("⋮", color = ArcadeText, fontSize = 27.sp, modifier = Modifier.clickable { menuExpanded = true }.padding(horizontal = 12.dp))
                DropdownMenu(expanded = menuExpanded, onDismissRequest = { menuExpanded = false }) {
                    DropdownMenuItem(text = { Text("Estudio de creador") }, onClick = { menuExpanded = false; onStudio() })
                    DropdownMenuItem(text = { Text("Iniciar un directo") }, onClick = { menuExpanded = false; onLive() })
                    DropdownMenuItem(text = { Text("Configuración y privacidad") }, onClick = { menuExpanded = false; onSettings() })
                    DropdownMenuItem(text = { Text("Cerrar sesión") }, onClick = { menuExpanded = false; onSignOut() })
                }
            }
        }

        Box(Modifier.fillMaxWidth().height(166.dp).clip(RoundedCornerShape(18.dp)).background(
            Brush.linearGradient(listOf(Color(0xFF123A68), Color(0xFF30205D), Color(0xFF10182F)))
        )) {
            if (coverUri != null) {
                AndroidView(
                    factory = { ImageView(it).apply { scaleType = ImageView.ScaleType.CENTER_CROP } },
                    update = { it.setImageURI(Uri.parse(coverUri)) },
                    modifier = Modifier.fillMaxSize()
                )
            } else {
                Column(Modifier.align(Alignment.Center), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("SOCIAL ARCADE", color = Color.White.copy(alpha = 0.9f), fontSize = 22.sp, fontWeight = FontWeight.Black, letterSpacing = 2.sp)
                    Text("TU CANAL · TU COMUNIDAD · TUS PARTIDAS", color = Color.White.copy(alpha = 0.7f), fontSize = 8.sp, letterSpacing = 1.sp)
                }
            }
            Surface(color = Color.Black.copy(alpha = 0.55f), shape = RoundedCornerShape(30.dp), modifier = Modifier.align(Alignment.TopEnd).padding(9.dp).clickable { coverPicker.launch(arrayOf("image/*")) }) {
                Text("✎ Cambiar portada", color = Color.White, fontSize = 9.sp, modifier = Modifier.padding(horizontal = 10.dp, vertical = 7.dp))
            }
        }

        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.size(88.dp).clip(CircleShape).background(ArcadeSurfaceAlt), contentAlignment = Alignment.Center) {
                if (avatarUri != null) {
                    AndroidView(
                        factory = { ImageView(it).apply { scaleType = ImageView.ScaleType.CENTER_CROP } },
                        update = { it.setImageURI(Uri.parse(avatarUri)) },
                        modifier = Modifier.fillMaxSize()
                    )
                } else {
                    Text(localName.firstOrNull()?.uppercase() ?: "S", color = ArcadeCyan, fontSize = 34.sp, fontWeight = FontWeight.Black)
                }
                Surface(color = ArcadeCyan, shape = CircleShape, modifier = Modifier.align(Alignment.BottomEnd).clickable { avatarPicker.launch(arrayOf("image/*")) }) {
                    Text("＋", color = ArcadeBackground, fontSize = 15.sp, fontWeight = FontWeight.Black, modifier = Modifier.padding(horizontal = 7.dp, vertical = 2.dp))
                }
            }
            Column(Modifier.weight(1f).padding(bottom = 5.dp), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(localName.ifBlank { "Tu perfil" }, color = ArcadeText, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                    if (isVerified) {
                        Surface(color = Color(0xFF1877F2), shape = CircleShape) {
                            Text("✓", color = Color.White, fontSize = 10.sp, fontWeight = FontWeight.Black, modifier = Modifier.padding(horizontal = 5.dp, vertical = 2.dp))
                        }
                    }
                }
                Text("@"+localHandle.ifBlank { "tu_usuario" }, color = ArcadeMuted, fontSize = 11.sp)
                Text("CREADOR DE SOCIAL ARCADE", color = ArcadeCyan, fontSize = 8.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp)
            }
            Text("✎ Editar", color = ArcadeCyan, fontSize = 10.sp, modifier = Modifier.clickable { editing = !editing }.padding(bottom = 12.dp))
        }

        if (editing) {
            Surface(color = ArcadeSurface, shape = RoundedCornerShape(14.dp), modifier = Modifier.fillMaxWidth()) {
                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("EDITAR PERFIL", color = ArcadeCyan, fontWeight = FontWeight.Bold, fontSize = 10.sp)
                    BasicTextField(value = localName, onValueChange = { localName = it.take(40) }, singleLine = true, modifier = Modifier.fillMaxWidth().background(ArcadeBackground, RoundedCornerShape(8.dp)).padding(10.dp), textStyle = MaterialTheme.typography.bodySmall.copy(color = ArcadeText), decorationBox = { inner -> Box { if (localName.isEmpty()) Text("Nombre", color = ArcadeMuted); inner() } })
                    BasicTextField(value = localHandle, onValueChange = { localHandle = it.lowercase().filter { ch -> ch in 'a'..'z' || ch in '0'..'9' || ch == '_' }.take(20) }, singleLine = true, modifier = Modifier.fillMaxWidth().background(ArcadeBackground, RoundedCornerShape(8.dp)).padding(10.dp), textStyle = MaterialTheme.typography.bodySmall.copy(color = ArcadeText), decorationBox = { inner -> Box { if (localHandle.isEmpty()) Text("@usuario", color = ArcadeMuted); inner() } })
                    BasicTextField(value = bio, onValueChange = { bio = it.take(160) }, modifier = Modifier.fillMaxWidth().background(ArcadeBackground, RoundedCornerShape(8.dp)).padding(10.dp), textStyle = MaterialTheme.typography.bodySmall.copy(color = ArcadeText), decorationBox = { inner -> Box { if (bio.isEmpty()) Text("Biografía", color = ArcadeMuted); inner() } })
                    Text("Nombre, @usuario y biografía se guardan en tu cuenta. La foto y portada siguen siendo una vista previa local.", color = ArcadeMuted, fontSize = 9.sp, lineHeight = 14.sp)
                    Button(
                        onClick = {
                            scope.launch {
                                try {
                                    onSaveProfile(localName, localHandle, bio)
                                    editing = false
                                    saveNotice = "Perfil guardado correctamente."
                                } catch (error: Exception) {
                                    val message = error.message.orEmpty()
                                    saveNotice = if (message.contains("duplicate key", ignoreCase = true) ||
                                        message.contains("sa_profiles_username_lower_uidx", ignoreCase = true)
                                    ) "Ese @usuario ya está ocupado. Prueba con otro." else {
                                        error.message ?: "No se pudo guardar el perfil."
                                    }
                                }
                            }
                        },
                        enabled = localName.trim().length in 2..40 && localHandle.length in 3..20,
                        modifier = Modifier.fillMaxWidth(),
                        colors = ButtonDefaults.buttonColors(containerColor = ArcadeCyan, contentColor = ArcadeBackground)
                    ) { Text("Guardar cambios") }
                    if (saveNotice.isNotBlank()) Text(saveNotice, color = ArcadeMuted, fontSize = 10.sp)
                }
            }
        } else {
            Text(bio, color = ArcadeText, fontSize = 11.sp, lineHeight = 16.sp)
        }

        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) { Text("0", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 17.sp); Text("Publicaciones", color = ArcadeMuted, fontSize = 9.sp) }
            Column(horizontalAlignment = Alignment.CenterHorizontally) { Text("0", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 17.sp); Text("Seguidores", color = ArcadeMuted, fontSize = 9.sp) }
            Column(horizontalAlignment = Alignment.CenterHorizontally) { Text("0", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 17.sp); Text("Siguiendo", color = ArcadeMuted, fontSize = 9.sp) }
            Column(horizontalAlignment = Alignment.CenterHorizontally) { Text("0", color = ArcadeText, fontWeight = FontWeight.Bold, fontSize = 17.sp); Text("Me gusta", color = ArcadeMuted, fontSize = 9.sp) }
        }

        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Button(onClick = onStudio, modifier = Modifier.weight(1f), colors = ButtonDefaults.buttonColors(containerColor = ArcadeCyan, contentColor = ArcadeBackground)) { Text("Creator Studio", fontSize = 10.sp) }
            Button(onClick = onLive, modifier = Modifier.weight(1f), colors = ButtonDefaults.buttonColors(containerColor = ArcadeMagenta, contentColor = Color.White)) { Text("◉ LIVE", fontSize = 10.sp) }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(5.dp), modifier = Modifier.fillMaxWidth()) {
            listOf("Publicaciones", "Clips", "Privados", "Compartidos", "Favoritos").forEach { item ->
                val active = section == item
                Surface(color = if (active) ArcadeCyan.copy(alpha = 0.16f) else ArcadeSurface, shape = RoundedCornerShape(8.dp), modifier = Modifier.weight(1f).clickable { section = item }) {
                    Text(when(item) { "Publicaciones" -> "▦"; "Clips" -> "▣"; "Privados" -> "▢"; "Compartidos" -> "↗"; else -> "♡" }, color = if (active) ArcadeCyan else ArcadeMuted, fontSize = 15.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center, modifier = Modifier.padding(vertical = 10.dp))
                }
            }
        }
        Box(Modifier.fillMaxWidth().height(210.dp), contentAlignment = Alignment.Center) {
            EmptyState(
                symbol = when (section) { "Clips" -> "▣"; "Privados" -> "▢"; "Compartidos" -> "↗"; "Favoritos" -> "♡"; else -> "▦" },
                title = when (section) { "Clips" -> "Todavía no hay clips"; "Privados" -> "Tu contenido privado"; "Compartidos" -> "Aún no has compartido"; "Favoritos" -> "Tus favoritos aparecerán aquí"; else -> "Tu galería está lista" },
                message = when (section) { "Clips" -> "Los mejores momentos de tus partidas aparecerán aquí."; "Privados" -> "Solo tú podrás ver las publicaciones privadas."; "Compartidos" -> "Aquí aparecerá el contenido que compartas."; "Favoritos" -> "Guarda publicaciones para encontrarlas fácilmente."; else -> "Publica fotos y vídeos para crear tu cuadrícula de contenido." }
            )
        }
    }
}

@Composable
private fun SettingsScreen(onBack: () -> Unit) {
    var privateProfile by remember { mutableStateOf(false) }
    var notifications by remember { mutableStateOf(true) }
    var autoplay by remember { mutableStateOf(true) }
    Column(modifier = Modifier.fillMaxSize().background(ArcadeBackground), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Text("‹  Volver al perfil", color = ArcadeCyan, modifier = Modifier.clickable(onClick = onBack))
        Text("Configuración y privacidad", color = ArcadeText, fontSize = 24.sp, fontWeight = FontWeight.Bold)
        Text("Preferencias guardadas solo durante esta sesión de vista previa.", color = ArcadeMuted, fontSize = 12.sp)
        SettingsToggle("Perfil privado", "Oculta tu contenido en esta vista previa.", privateProfile) { privateProfile = it }
        SettingsToggle("Notificaciones", "Preferencia local de avisos.", notifications) { notifications = it }
        SettingsToggle("Reproducción automática", "Preferencia local para vídeos.", autoplay) { autoplay = it }
        Text("La privacidad de cuenta, los permisos y la sincronización entre dispositivos requieren una cuenta y backend conectados.", color = ArcadeMuted, fontSize = 11.sp, lineHeight = 16.sp)
    }
}

@Composable
private fun SettingsToggle(title: String, description: String, checked: Boolean, onChange: (Boolean) -> Unit) {
    Surface(color = ArcadeSurface, shape = RoundedCornerShape(14.dp), modifier = Modifier.fillMaxWidth().clickable { onChange(!checked) }) {
        Row(modifier = Modifier.fillMaxWidth().padding(16.dp), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(title, color = ArcadeText, fontWeight = FontWeight.Bold)
                Text(description, color = ArcadeMuted, fontSize = 11.sp)
            }
            Text(if (checked) "ACTIVO" else "INACTIVO", color = if (checked) ArcadeCyan else ArcadeMuted, fontSize = 10.sp, fontWeight = FontWeight.Bold)
        }
    }
}

@Composable
private fun CreatorStudioScreen(onBack: () -> Unit, onLive: () -> Unit) {
    Column(modifier = Modifier.fillMaxSize().background(ArcadeBackground), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text("‹  Perfil", color = ArcadeCyan, modifier = Modifier.clickable(onClick = onBack))
            Text("CREATOR STUDIO", color = ArcadeMuted, fontSize = 10.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.5.sp)
        }
        Text("Estudio de creador", color = ArcadeText, fontSize = 26.sp, fontWeight = FontWeight.Bold)
        Text("Administra tu contenido y prepara tus transmisiones.", color = ArcadeMuted, fontSize = 13.sp)
        FeatureCard("▣", "Contenido", "Gestiona vídeos, fotos, borradores y publicaciones.")
        FeatureCard("▤", "Analíticas", "Visualizaciones, retención e interacción cuando haya datos reales.")
        FeatureCard("◈", "Coin y comunidad", "Consulta interacciones y actividad de tu audiencia.")
        FeatureCard("◉", "Centro de directos", "Prepara el título, la categoría y la privacidad de tu transmisión.")
        Button(onClick = onLive, modifier = Modifier.fillMaxWidth(), colors = ButtonDefaults.buttonColors(containerColor = ArcadeMagenta, contentColor = Color.White)) {
            Text("Preparar un directo")
        }
        Text("Panel de interfaz: estadísticas, publicación y transmisión necesitan conexión al servidor.", color = ArcadeMuted, fontSize = 11.sp, lineHeight = 16.sp)
    }
}

@Composable
private fun FeatureCard(symbol: String, title: String, description: String) {
    Card(colors = CardDefaults.cardColors(containerColor = ArcadeSurface), shape = RoundedCornerShape(15.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Text(symbol, color = ArcadeCyan, fontSize = 25.sp, fontWeight = FontWeight.Bold)
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(title, color = ArcadeText, fontWeight = FontWeight.Bold)
                Text(description, color = ArcadeMuted, fontSize = 12.sp, lineHeight = 17.sp)
            }
        }
    }
}

@Composable
private fun EmptyState(symbol: String, title: String, message: String) {
    Column(
        modifier = Modifier.fillMaxSize().padding(bottom = 28.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Box(
            modifier = Modifier.size(86.dp).background(ArcadeSurface, RoundedCornerShape(26.dp)),
            contentAlignment = Alignment.Center
        ) {
            Text(symbol, color = ArcadeCyan, fontSize = 34.sp, fontWeight = FontWeight.Black)
        }
        Spacer(Modifier.height(20.dp))
        Text(title, color = ArcadeText, fontSize = 21.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(8.dp))
        Text(message, color = ArcadeMuted, fontSize = 13.sp, lineHeight = 20.sp)
    }
}
