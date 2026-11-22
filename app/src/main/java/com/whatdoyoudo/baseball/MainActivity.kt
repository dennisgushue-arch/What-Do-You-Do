package com.whatdoyoudo.baseball

import android.content.Context
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val Navy = Color(0xFF0C1B32)
private val Panel = Color(0xFF152A45)
private val PanelLight = Color(0xFF1C3955)
private val Grass = Color(0xFF2A8859)
private val Gold = Color(0xFFFFC44D)
private val TextWhite = Color(0xFFF7F9FC)
private val Muted = Color(0xFFB6C7D8)
private val Good = Color(0xFF83E5A8)
private val Bad = Color(0xFFFFA4A4)

private enum class Page { HOME, QUICK_GAME, SEASON_GAME, RESULTS, PLAYER, HELP, FIELD_CHALLENGE }
private enum class Mode { QUICK, SEASON }

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(
                colorScheme = darkColorScheme(
                    primary = Gold,
                    onPrimary = Navy,
                    background = Navy,
                    surface = Panel,
                    onSurface = TextWhite,
                    onBackground = TextWhite
                )
            ) { BaseballGame() }
        }
    }
}

@Composable
private fun BaseballGame() {
    val context = androidx.compose.ui.platform.LocalContext.current
    val prefs = remember { context.getSharedPreferences("baseball_progress_v1", Context.MODE_PRIVATE) }

    var page by remember { mutableStateOf(Page.HOME) }
    var mode by remember { mutableStateOf(Mode.QUICK) }
    var position by remember { mutableStateOf(prefs.getString("position", "SS") ?: "SS") }
    var xp by remember { mutableIntStateOf(prefs.getInt("xp", 0)) }
    var bestStreak by remember { mutableIntStateOf(prefs.getInt("best_streak", 0)) }
    var streak by remember { mutableIntStateOf(0) }
    var correctTotal by remember { mutableIntStateOf(prefs.getInt("correct_total", 0)) }
    var answeredTotal by remember { mutableIntStateOf(prefs.getInt("answered_total", 0)) }
    var seasonIndex by remember { mutableIntStateOf(prefs.getInt("season_index", 0)) }
    var wins by remember { mutableIntStateOf(prefs.getInt("wins", 0)) }
    var losses by remember { mutableIntStateOf(prefs.getInt("losses", 0)) }
    var ties by remember { mutableIntStateOf(prefs.getInt("ties", 0)) }
    var gamePlayIndex by remember { mutableIntStateOf(0) }
    var gameCorrect by remember { mutableIntStateOf(0) }
    var selected by remember { mutableIntStateOf(-1) }
    var gameFinished by remember { mutableStateOf(false) }
    var finalTeamRuns by remember { mutableIntStateOf(0) }
    var finalOpponentRuns by remember { mutableIntStateOf(0) }
    var confirmReset by remember { mutableStateOf(false) }

    val gameLength = if (mode == Mode.QUICK) 5 else 3
    val scenario: GameScenario = demoScenarios[
        if (mode == Mode.QUICK) gamePlayIndex % demoScenarios.size
        else (seasonIndex * 3 + gamePlayIndex) % demoScenarios.size
    ]

    fun startGame(newMode: Mode) {
        mode = newMode
        gamePlayIndex = 0
        gameCorrect = 0
        selected = -1
        gameFinished = false
        page = if (newMode == Mode.QUICK) Page.QUICK_GAME else Page.SEASON_GAME
    }

    fun choose(option: Int) {
        if (selected != -1) return
        selected = option
        val right = option == scenario.correct
        answeredTotal += 1
        xp += if (right) 10 else 2
        if (right) {
            gameCorrect += 1
            correctTotal += 1
            streak += 1
            if (streak > bestStreak) bestStreak = streak
        } else streak = 0
        prefs.edit()
            .putInt("xp", xp)
            .putInt("correct_total", correctTotal)
            .putInt("answered_total", answeredTotal)
            .putInt("best_streak", bestStreak)
            .apply()
    }

    fun nextPlay() {
        if (gamePlayIndex < gameLength - 1) {
            gamePlayIndex += 1
            selected = -1
            return
        }
        if (mode == Mode.SEASON && !gameFinished) {
            // These are simplified game results, NOT a full baseball simulation.
            // We model three high-leverage decisions as influencing the final score.
            finalTeamRuns = 1 + gameCorrect
            finalOpponentRuns = 1 + ((seasonIndex + 1) % 3)
            when {
                finalTeamRuns > finalOpponentRuns -> wins += 1
                finalTeamRuns < finalOpponentRuns -> losses += 1
                else -> ties += 1
            }
            seasonIndex += 1
            prefs.edit()
                .putInt("season_index", seasonIndex)
                .putInt("wins", wins)
                .putInt("losses", losses)
                .putInt("ties", ties)
                .apply()
        }
        gameFinished = true
        page = Page.RESULTS
    }

    Column(
        modifier = Modifier.fillMaxSize().background(Navy)
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 18.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text("⚾  WHAT DO YOU DO?", color = Gold, fontSize = 20.sp, fontWeight = FontWeight.Black,
                modifier = Modifier.weight(1f))
            if (page != Page.HOME) {
                TextButton(onClick = { page = Page.HOME }) { Text("Home", color = Muted) }
            }
        }
        when (page) {
            Page.HOME -> {
                Text("EVERY PLAY IS YOUR CALL", color = TextWhite, fontWeight = FontWeight.Black, fontSize = 26.sp)
                Text("Think fast. Make the play. Build your baseball IQ.", color = Muted)
                PanelCard {
                    Text("YOUR PLAYER", color = Gold, fontSize = 13.sp, fontWeight = FontWeight.Bold)
                    Text("Position: $position     •     $xp XP", fontSize = 18.sp, color = TextWhite)
                    Text("Correct decisions: $correctTotal / $answeredTotal", color = Muted)
                }

                GameButton("PLAY THIRD BASE CHALLENGE") { page = Page.FIELD_CHALLENGE }
                GameButton("⚡  QUICK PLAY  ·  5 CHALLENGES") { startGame(Mode.QUICK) }
                GameButton("🏆  SEASON MODE  ·  ${seasonIndex}/6 GAMES") {
                    if (seasonIndex < 6) startGame(Mode.SEASON) else page = Page.RESULTS.also {
                        mode = Mode.SEASON
                        gameFinished = true
                    }
                }
                PanelCard {
                    Text("SEASON STANDINGS", color = Gold, fontWeight = FontWeight.Bold)
                    Text("$wins Wins   •   $losses Losses   •   $ties Ties", color = TextWhite, fontSize = 17.sp)
                    Text("Complete three important plays per game. Your choices influence a simplified final score.", color = Muted)
                }
                GameButton("👕  MY PLAYER", outlined = true) { page = Page.PLAYER }
                GameButton("❔  HOW TO PLAY", outlined = true) { page = Page.HELP }
            }

            Page.FIELD_CHALLENGE -> {
                InteractiveFieldChallenge()
            }
            Page.QUICK_GAME, Page.SEASON_GAME -> {
                Text(if (mode == Mode.QUICK) "QUICK PLAY" else "SEASON · GAME ${seasonIndex + 1} OF 6",
                    color = Gold, fontSize = 13.sp, fontWeight = FontWeight.Black)
                Text("Play ${gamePlayIndex + 1} of $gameLength    •    $gameCorrect correct", color = Muted)
                LinearProgressIndicator(
                    progress = { (gamePlayIndex + 1).toFloat() / gameLength },
                    modifier = Modifier.fillMaxWidth().height(6.dp),
                    color = Gold, trackColor = PanelLight
                )
                Text(scenario.title, color = TextWhite, fontSize = 25.sp, fontWeight = FontWeight.Black)
                Text("${scenario.position}   |   ${scenario.outs} out${if (scenario.outs == 1) "" else "s"}   |   ${runnersText(scenario.runners)}",
                    color = Muted, fontSize = 14.sp)

                Text(
                    text = "⚾  ${scenario.outs} OUTS  •  ${runnersText(scenario.runners).uppercase()}",
                    color = Navy,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(Gold, RoundedCornerShape(12.dp))
                        .padding(12.dp)
                )
                BaseballDiamond(runners = scenario.runners, highlightBase = if (selected < 0) 0 else scenario.throwTo)
                PanelCard {
                    Text("THE SITUATION", color = Gold, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                    Text(scenario.situation, color = TextWhite, fontSize = 16.sp)
                }
                Text("WHAT DO YOU DO?", color = Gold, fontWeight = FontWeight.Black, fontSize = 19.sp)
                scenario.options.forEachIndexed { i, option ->
                    Button(
                        onClick = { choose(i) },
                        enabled = selected == -1,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = if (selected == i) Gold else PanelLight,
                            contentColor = if (selected == i) Navy else TextWhite,
                            disabledContainerColor = when {
                                selected == i && i == scenario.correct -> Color(0xFF246B48)
                                selected == i -> Color(0xFF793E44)
                                else -> Panel
                            },
                            disabledContentColor = TextWhite
                        ),
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier.fillMaxWidth().defaultMinSize(minHeight = 58.dp)
                    ) {
                        Text(option, textAlign = TextAlign.Start, modifier = Modifier.fillMaxWidth(), fontSize = 15.sp)
                    }
                }
                if (selected >= 0) {
                    PanelCard {
                        Text(if (selected == scenario.correct) "✓  GREAT DECISION!" else "↻  LEARNING MOMENT",
                            color = if (selected == scenario.correct) Good else Bad,
                            fontWeight = FontWeight.Black, fontSize = 17.sp)
                        Text(scenario.feedback[selected], color = TextWhite)
                        Text("COACH'S TIP", color = Gold, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                        Text(scenario.coachTip, color = Muted)
                        Text(if (selected == scenario.correct) "+10 XP" else "+2 XP for learning", color = Gold)
                    }
                    GameButton(if (gamePlayIndex == gameLength - 1) "SEE RESULTS →" else "NEXT PLAY →") { nextPlay() }
                }
            }
            Page.RESULTS -> {
                Text(if (mode == Mode.QUICK) "QUICK PLAY COMPLETE!" else if (seasonIndex == 6) "SEASON COMPLETE!" else "FINAL SCORE",
                    fontSize = 27.sp, fontWeight = FontWeight.Black, color = Gold)
                PanelCard {
                    if (mode == Mode.SEASON) {
                        if (finalTeamRuns > 0) {
                            Text("YOUR TEAM   $finalTeamRuns : $finalOpponentRuns   OPPONENT", color = TextWhite,
                                fontWeight = FontWeight.Bold, fontSize = 18.sp)
                        }
                        Text("Record: $wins W  ·  $losses L  ·  $ties T", color = Muted)
                        Text("Prototype rule: three key decisions influence the final score; other innings are simplified. These are not fully simulated baseball games.", color = Muted, fontSize = 13.sp)
                    } else {
                        Text("$gameCorrect OF 5 CORRECT", fontSize = 24.sp, fontWeight = FontWeight.Black, color = TextWhite)
                        Text("You earned ${gameCorrect * 10 + (5 - gameCorrect) * 2} XP this round.", color = Muted)
                    }
                }
                if (mode == Mode.SEASON && seasonIndex < 6) {
                    GameButton("NEXT SEASON GAME →") { startGame(Mode.SEASON) }
                } else if (mode == Mode.SEASON) {
                    Text("🏆 You finished a six-game training season!", color = Good, fontSize = 18.sp)
                    GameButton("PLAY ANOTHER SEASON") { confirmReset = true }
                } else {
                    GameButton("PLAY AGAIN") { startGame(Mode.QUICK) }
                }
                GameButton("BACK TO HOME", outlined = true) { page = Page.HOME }
            }
            Page.PLAYER -> {
                Text("MY PLAYER", fontSize = 28.sp, color = Gold, fontWeight = FontWeight.Black)
                PanelCard {
                    Text("⚾  Player Card", color = TextWhite, fontSize = 22.sp, fontWeight = FontWeight.Bold)
                    Text("Career XP: $xp    •    Best streak: $bestStreak", color = Muted)
                    Text("Career accuracy: ${if (answeredTotal == 0) "—" else "${(correctTotal * 100) / answeredTotal}%"}", color = Muted)
                }
                Text("Choose your favorite position", color = TextWhite, fontWeight = FontWeight.Bold)
                listOf("P", "C", "1B", "2B", "3B", "SS", "LF", "CF", "RF").chunked(3).forEach { group ->
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        group.forEach { item ->
                            Button(
                                onClick = { position = item; prefs.edit().putString("position", item).apply() },
                                modifier = Modifier.weight(1f),
                                colors = ButtonDefaults.buttonColors(containerColor = if (item == position) Gold else PanelLight,
                                    contentColor = if (item == position) Navy else TextWhite)
                            ) { Text(item) }
                        }
                    }
                }
                Text("Your choice customizes your player card. Position-specific challenges will be added in a later update.", color = Muted)
                GameButton("HOME") { page = Page.HOME }
            }
            Page.HELP -> {
                Text("HOW TO PLAY", fontSize = 28.sp, color = Gold, fontWeight = FontWeight.Black)
                PanelCard {
                    Text("⚡ Quick Play", color = Gold, fontWeight = FontWeight.Bold)
                    Text("Answer five realistic baseball situations, earn XP, and learn from a coach's explanation.", color = TextWhite)
                }
                PanelCard {
                    Text("🏆 Season Mode", color = Gold, fontWeight = FontWeight.Bold)
                    Text("Complete six games. Each game asks you to solve three important situations. Your decisions influence a simplified result.", color = TextWhite)
                }
                PanelCard {
                    Text("🔒 Designed for practice", color = Gold, fontWeight = FontWeight.Bold)
                    Text("No login, no ads, no chat, no internet required. Progress stays on this device. Scenarios are educational examples; specific youth league rules and coach calls may vary.", color = TextWhite)
                }
                GameButton("HOME") { page = Page.HOME }
            }
        }
        Spacer(Modifier.height(12.dp))
    }

    if (confirmReset) {
        AlertDialog(
            onDismissRequest = { confirmReset = false },
            title = { Text("Reset season?") },
            text = { Text("Your season record will start over. Career XP will be kept.") },
            confirmButton = {
                TextButton(onClick = {
                    seasonIndex = 0; wins = 0; losses = 0; ties = 0
                    prefs.edit().putInt("season_index", 0).putInt("wins", 0)
                        .putInt("losses", 0).putInt("ties", 0).apply()
                    confirmReset = false
                    startGame(Mode.SEASON)
                }) { Text("Reset and play") }
            },
            dismissButton = { TextButton(onClick = { confirmReset = false }) { Text("Cancel") } }
        )
    }
}

private fun runnersText(runners: Set<Int>): String = when {
    runners.isEmpty() -> "Bases empty"
    runners.size == 3 -> "Bases loaded"
    else -> runners.sorted().joinToString(" + ") {
        when (it) { 1 -> "1st"; 2 -> "2nd"; else -> "3rd" }
    } + " occupied"
}

@Composable
private fun PanelCard(content: @Composable ColumnScope.() -> Unit) {
    Column(
        modifier = Modifier.fillMaxWidth().background(Panel, RoundedCornerShape(17.dp)).padding(17.dp),
        verticalArrangement = Arrangement.spacedBy(9.dp), content = content
    )
}

@Composable
private fun GameButton(label: String, outlined: Boolean = false, action: () -> Unit) {
    if (outlined) {
        OutlinedButton(
            onClick = action, modifier = Modifier.fillMaxWidth().defaultMinSize(minHeight = 55.dp),
            border = androidx.compose.foundation.BorderStroke(1.dp, Gold), shape = RoundedCornerShape(14.dp)
        ) { Text(label, color = Gold, fontWeight = FontWeight.Black) }
    } else {
        Button(
            onClick = action, modifier = Modifier.fillMaxWidth().defaultMinSize(minHeight = 57.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Gold, contentColor = Navy),
            shape = RoundedCornerShape(14.dp)
        ) { Text(label, fontWeight = FontWeight.Black) }
    }
}

@Composable
private fun BaseballDiamond(runners: Set<Int>, highlightBase: Int) {
    Canvas(
        modifier = Modifier.fillMaxWidth().height(250.dp)
            .background(Grass, RoundedCornerShape(18.dp))
            .border(2.dp, Color(0xFF3DAA76), RoundedCornerShape(18.dp))
    ) {
        val w = size.width
        val h = size.height
        val home = Offset(w * .5f, h * .86f)
        val first = Offset(w * .78f, h * .58f)
        val second = Offset(w * .5f, h * .31f)
        val third = Offset(w * .22f, h * .58f)
        val bases = listOf(home, first, second, third)
        val infield = Path().apply {
            moveTo(home.x, home.y); lineTo(first.x, first.y); lineTo(second.x, second.y)
            lineTo(third.x, third.y); close()
        }
        drawPath(infield, Color(0xFFB77F51))
        drawPath(infield, Color.White.copy(alpha = .75f), style = Stroke(width = 3f))
        listOf(first, second, third).forEach { p -> drawCircle(Color.White, radius = 9f, center = p) }
        drawCircle(Color.White, radius = 8f, center = home)
        drawCircle(Color(0xFFE4CFB1), radius = 7f, center = Offset(w * .5f, h * .59f))
        // Blue dots are fielders; orange dots mark the occupied bases.
        val defenders = listOf(
            Offset(w * .5f, h * .67f), Offset(w * .86f, h * .56f),
            Offset(w * .65f, h * .38f), Offset(w * .35f, h * .38f),
            Offset(w * .14f, h * .56f), Offset(w * .18f, h * .20f),
            Offset(w * .5f, h * .13f), Offset(w * .82f, h * .20f)
        )
        defenders.forEach { p -> drawCircle(Color(0xFF2443B0), radius = 8f, center = p) }
        runners.forEach { base -> if (base in 1..3) {
            val p = bases[base]
            drawCircle(Color(0xFFFFA83D), radius = 12f, center = Offset(p.x + 14f, p.y - 13f))
        }}
        if (highlightBase in 1..4) {
            val destination = when (highlightBase) { 1 -> first; 2 -> second; 3 -> third; else -> home }
            val origin = Offset(w * .5f, h * .56f)
            drawLine(Gold, origin, destination, strokeWidth = 7f, cap = StrokeCap.Round)
            drawCircle(Gold, radius = 11f, center = destination)
        }
    }
}
