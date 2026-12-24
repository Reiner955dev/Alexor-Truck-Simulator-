package com.socialarcade.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.Image
import androidx.compose.ui.res.painterResource
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val ArcadeBackground = Color(0xFF080B1E)
private val ArcadeSurface = Color(0xFF141A31)
private val ArcadeCyan = Color(0xFF00D8FF)
private val ArcadeMagenta = Color(0xFFFF3CCB)
private val ArcadeText = Color(0xFFF5F7FF)
private val ArcadeMuted = Color(0xFF9AA5C4)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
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
}

@Composable
private fun SocialArcadeApp() {
    var selectedTab by remember { mutableIntStateOf(0) }
    val tabs = listOf("Inicio", "Explorar", "Crear", "Directos", "Perfil")
    val symbols = listOf("⌂", "⌕", "+", "◉", "●")

    Scaffold(
        containerColor = ArcadeBackground,
        bottomBar = {
            NavigationBar(containerColor = ArcadeSurface) {
                tabs.forEachIndexed { index, label ->
                    NavigationBarItem(
                        selected = selectedTab == index,
                        onClick = { selectedTab = index },
                        icon = { Text(symbols[index], fontSize = 21.sp, fontWeight = FontWeight.Bold) },
                        label = { Text(label, fontSize = 10.sp) }
                    )
                }
            }
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .background(ArcadeBackground)
                .padding(padding)
                .padding(horizontal = 20.dp, vertical = 16.dp),
            verticalArrangement = Arrangement.spacedBy(18.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Image(
                        painter = painterResource(id = R.drawable.ic_launcher_foreground),
                        contentDescription = "Social Arcade logo",
                        modifier = Modifier.size(42.dp)
                    )
                    Column {
                        Text("SOCIAL ARCADE", color = ArcadeText, fontSize = 20.sp, fontWeight = FontWeight.Black)
                        Text("PLAY. SHARE. CONNECT.", color = ArcadeCyan, fontSize = 9.sp, fontWeight = FontWeight.Bold, letterSpacing = 2.sp)
                    }
                }
                Surface(shape = RoundedCornerShape(50), color = ArcadeSurface) {
                    Text("Coin  0", modifier = Modifier.padding(horizontal = 14.dp, vertical = 9.dp), color = Color(0xFFFFD34E), fontWeight = FontWeight.Bold, fontSize = 12.sp)
                }
            }

            when (selectedTab) {
                0 -> EmptyFeed()
                1 -> EmptySection("Explorar", "Aquí aparecerán juegos, vídeos y creadores cuando la comunidad publique contenido.")
                2 -> EmptySection("Crear contenido", "La publicación de vídeos y clips estará disponible cuando conectemos el sistema de subida.")
                3 -> EmptySection("Directos", "Todavía no hay transmisiones en vivo.")
                else -> EmptySection("Tu perfil", "Inicia sesión para crear tu perfil de Social Arcade.")
            }
        }
    }
}

@Composable
private fun EmptyFeed() {
    Column(
        modifier = Modifier.fillMaxSize(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Box(
            modifier = Modifier
                .size(92.dp)
                .background(ArcadeSurface, RoundedCornerShape(28.dp)),
            contentAlignment = Alignment.Center
        ) {
            Text("▶", color = ArcadeCyan, fontSize = 38.sp, fontWeight = FontWeight.Black)
        }
        Spacer(Modifier.size(22.dp))
        Text("Tu feed empieza aquí", color = ArcadeText, fontSize = 23.sp, fontWeight = FontWeight.Bold)
        Text(
            "Todavía no hay vídeos. Cuando los creadores publiquen,\naparecerán aquí en formato vertical.",
            color = ArcadeMuted,
            fontSize = 13.sp,
            lineHeight = 20.sp
        )
        Spacer(Modifier.size(22.dp))
        Button(
            onClick = { },
            colors = ButtonDefaults.buttonColors(containerColor = ArcadeCyan, contentColor = ArcadeBackground),
            shape = RoundedCornerShape(14.dp)
        ) {
            Text("Descubrir Social Arcade", fontWeight = FontWeight.Bold)
        }
    }
}

@Composable
private fun EmptySection(title: String, message: String) {
    Column(
        modifier = Modifier.fillMaxSize(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Text(title, color = ArcadeText, fontSize = 24.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.size(10.dp))
        Text(message, color = ArcadeMuted, fontSize = 14.sp, lineHeight = 21.sp)
    }
}
