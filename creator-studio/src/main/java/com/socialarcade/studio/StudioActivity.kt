package com.socialarcade.studio

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val Bg = Color(0xFF080B1E)
private val Panel = Color(0xFF151D36)
private val Cyan = Color(0xFF00D8FF)
private val Magenta = Color(0xFFFF3CCB)
private val White = Color(0xFFF5F7FF)
private val Muted = Color(0xFF9AA5C4)

class StudioActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(colorScheme = darkColorScheme(primary = Cyan, background = Bg, surface = Panel)) {
                StudioHome()
            }
        }
    }
}

@Composable
private fun StudioHome() {
    Column(Modifier.fillMaxSize().background(Bg).padding(20.dp), verticalArrangement = Arrangement.spacedBy(15.dp)) {
        Text("SOCIAL ARCADE", color = Cyan, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 2.sp)
        Text("Creator Studio", color = White, fontSize = 29.sp, fontWeight = FontWeight.Black)
        Text("Tu centro de control para crear y administrar contenido.", color = Muted, fontSize = 13.sp)
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
            MetricCard("Vídeos", "—", Modifier.weight(1f))
            MetricCard("Seguidores", "—", Modifier.weight(1f))
            MetricCard("Coin", "—", Modifier.weight(1f))
        }
        StudioCard("▣", "Biblioteca de contenido", "Publicaciones, vídeos, fotos y borradores.")
        StudioCard("▤", "Analíticas", "Visualizaciones, tiempo de reproducción y participación.")
        StudioCard("◈", "Comunidad", "Comentarios, moderación, reportes y seguidores.")
        StudioCard("◉", "Centro de directos", "Preparación de transmisión, título, categoría y controles.")
        StudioCard("⚙", "Herramientas de creador", "Preferencias de publicación, privacidad y seguridad.")
        Spacer(Modifier.height(2.dp))
        Button(onClick = { }, modifier = Modifier.fillMaxWidth().height(52.dp), colors = ButtonDefaults.buttonColors(containerColor = Magenta, contentColor = Color.White), shape = RoundedCornerShape(14.dp)) {
            Text("Preparar transmisión en vivo", fontWeight = FontWeight.Bold)
        }
        Text("Interfaz preparada. Estadísticas, publicaciones y directos requieren iniciar sesión y conectar la API segura de Social Arcade.", color = Muted, fontSize = 10.sp, lineHeight = 15.sp)
    }
}

@Composable
private fun MetricCard(label: String, value: String, modifier: Modifier = Modifier) {
    Card(modifier = modifier, colors = CardDefaults.cardColors(containerColor = Panel), shape = RoundedCornerShape(14.dp)) {
        Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(5.dp)) {
            Text(value, color = Cyan, fontSize = 20.sp, fontWeight = FontWeight.Bold)
            Text(label, color = Muted, fontSize = 10.sp)
        }
    }
}

@Composable
private fun StudioCard(icon: String, title: String, description: String) {
    Card(colors = CardDefaults.cardColors(containerColor = Panel), shape = RoundedCornerShape(15.dp)) {
        Row(Modifier.fillMaxWidth().padding(15.dp), horizontalArrangement = Arrangement.spacedBy(13.dp)) {
            Text(icon, color = Cyan, fontSize = 23.sp, fontWeight = FontWeight.Bold)
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(title, color = White, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                Text(description, color = Muted, fontSize = 11.sp, lineHeight = 16.sp)
            }
        }
    }
}
