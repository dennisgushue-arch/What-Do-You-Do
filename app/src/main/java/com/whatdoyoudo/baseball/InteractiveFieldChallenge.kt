package com.whatdoyoudo.baseball




import android.graphics.Paint
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch

@Composable
fun InteractiveFieldChallenge() {
    var replay by remember { mutableIntStateOf(0) }
    var choice by remember { mutableStateOf<Int?>(null) }
    var phase by remember { mutableIntStateOf(0) }

    val ballX = remember { Animatable(0.50f) }
    val ballY = remember { Animatable(0.80f) }
    val runner = remember { Animatable(0f) }

    // First, a ground ball rolls toward third base.
    LaunchedEffect(replay) {
        choice = null
        phase = 0
        ballX.snapTo(0.50f)
        ballY.snapTo(0.80f)
        runner.snapTo(0f)

        coroutineScope {
            launch { ballX.animateTo(0.20f, tween(1100)) }
            launch { ballY.animateTo(0.56f, tween(1100)) }
            launch { runner.animateTo(0.35f, tween(1100)) }
        }

        phase = 1
    }

    // When the child taps a base, animate the throw.
    LaunchedEffect(choice) {
        val target = choice ?: return@LaunchedEffect
        phase = 2

        val targetX = when (target) {
            1 -> 0.80f
            2 -> 0.50f
            else -> 0.50f
        }
        val targetY = when (target) {
            1 -> 0.56f
            2 -> 0.32f
            else -> 0.80f
        }

        coroutineScope {
            launch { ballX.animateTo(targetX, tween(650)) }
            launch { ballY.animateTo(targetY, tween(650)) }
            launch { runner.animateTo(1f, tween(900)) }
        }

        // A throw to second triggers the relay to first.
        if (target == 2) {
            coroutineScope {
                launch { ballX.animateTo(0.80f, tween(650)) }
                launch { ballY.animateTo(0.56f, tween(650)) }
            }
        }

        phase = 3
    }

    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Text(
            "THIRD BASE CHALLENGE",
            color = Color(0xFFFFC44D),
            fontWeight = FontWeight.Black,
            fontSize = 22.sp
        )

        Text(
            when (phase) {
                0 -> "GROUND BALL TO THIRD!"
                1 -> "YOU FIELD IT! TAP A BASE TO THROW."
                2 -> "THROWING..."
                else -> when (choice) {
                    2 -> "DOUBLE PLAY! TWO OUTS ON ONE PLAY!"
                    1 -> "OUT AT FIRST! THE RUNNER ADVANCES."
                    else -> "NO PLAY AT HOME! THE RUNNERS ARE SAFE."
                }
            },
            color = Color.White,
            fontWeight = FontWeight.Bold,
            fontSize = 17.sp
        )

        Text(
            "1 OUT  |  RUNNER ON FIRST",
            color = Color(0xFFFFC44D),
            fontSize = 14.sp
        )

        Canvas(
            modifier = Modifier
                .fillMaxWidth()
                .height(380.dp)
                .pointerInput(phase) {
                    detectTapGestures { tap ->
                        if (phase == 1) {
                            val w = size.width.toFloat()
                            val h = size.height.toFloat()
                            val bases = listOf(
                                Triple(1, 0.80f, 0.56f),
                                Triple(2, 0.50f, 0.32f),
                                Triple(0, 0.50f, 0.80f)
                            )

                            val tapped = bases.firstOrNull {
                                val dx = tap.x - it.second * w
                                val dy = tap.y - it.third * h
                                dx * dx + dy * dy < (w * 0.12f) * (w * 0.12f)
                            }

                            if (tapped != null) choice = tapped.first
                        }
                    }
                }
        ) {
            val w = size.width
            val h = size.height

            val home = Offset(w * 0.50f, h * 0.80f)
            val first = Offset(w * 0.80f, h * 0.56f)
            val second = Offset(w * 0.50f, h * 0.32f)
            val third = Offset(w * 0.20f, h * 0.56f)

            drawRect(Color(0xFF287D49))

            val dirt = Path().apply {
                moveTo(home.x, home.y)
                lineTo(first.x, first.y)
                lineTo(second.x, second.y)
                lineTo(third.x, third.y)
                close()
            }
            drawPath(dirt, Color(0xFFB87842))

            val points = listOf(home, first, second, third, home)
            for (i in 0 until 4) {
                drawLine(
                    Color.White,
                    points[i],
                    points[i + 1],
                    strokeWidth = 4f
                )
            }

            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = android.graphics.Color.WHITE
                textAlign = Paint.Align.CENTER
                textSize = w * 0.036f
                isFakeBoldText = true
            }

            listOf(
                Triple("HOME", home, 0),
                Triple("1ST", first, 1),
                Triple("2ND", second, 2),
                Triple("3RD", third, 3)
            ).forEach { (name, point, _) ->
                drawCircle(Color.White, w * 0.027f, point)
                drawContext.canvas.nativeCanvas.drawText(
                    name,
                    point.x,
                    point.y + w * 0.065f,
                    paint
                )
            }

            // Blue circles represent fielders.
            drawCircle(Color(0xFF165DC8), w * 0.023f, Offset(w * 0.17f, h * 0.61f))
            drawCircle(Color(0xFF165DC8), w * 0.023f, Offset(w * 0.55f, h * 0.35f))
            drawCircle(Color(0xFF165DC8), w * 0.023f, Offset(w * 0.83f, h * 0.59f))

            // Yellow circle represents the runner heading to second.
            if (!(phase == 3 && choice == 2)) {
                val runnerX = first.x + (second.x - first.x) * runner.value
                val runnerY = first.y + (second.y - first.y) * runner.value

                drawCircle(
                    Color(0xFFFFD54F),
                    w * 0.025f,
                    Offset(runnerX, runnerY)
                )
            }

            // White baseball moves across the field.
            drawCircle(
                Color.White,
                w * 0.017f,
                Offset(w * ballX.value, h * ballY.value)
            )
        }

        if (phase == 3) {
            Button(
                onClick = { replay += 1 },
                shape = RoundedCornerShape(12.dp),
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("REPLAY THE PLAY")
            }
        }
    }
}
