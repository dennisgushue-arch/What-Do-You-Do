package com.whatdoyoudo.baseball


data class GameScenario(
    val id: Int,
    val title: String,
    val position: String,
    val outs: Int,
    val runners: Set<Int>, // 1 = first base, 2 = second base, 3 = third base
    val situation: String,
    val options: List<String>,
    val correct: Int,
    val feedback: List<String>,
    val coachTip: String,
    val skill: String,
    val throwTo: Int = 0 // 0 = no throw / movement, 1 = first, 2 = second, 3 = third, 4 = home
)

val demoScenarios = listOf(
    GameScenario(
        1, "Turn Two!", "Shortstop", 1, setOf(1),
        "One out, runner on first. A routine ground ball comes right to you. The second baseman is covering second, and you have plenty of time.",

        listOf("THROW TO 2ND", "THROW TO 1ST", "THROW HOME"),

        0,
        listOf("Correct! Get the force at second, then the second baseman can throw to first for the inning-ending double play.",
            "You could retire the batter, but you missed an easy chance to get two outs.",
            "No runner is coming home. This throw risks allowing both runners to advance."),
        "Know the outs before every pitch. With one out and a runner on first, look for two!", "Double plays", 2
    ),
    GameScenario(
        2, "Force at Home", "Third base", 1, setOf(1, 2, 3),
        "Bases loaded, one out. You field a sharp grounder near third. The catcher is ready at home, and you have an easy force out there. There is not enough time to turn a double play.",

        listOf("THROW TO 2ND", "THROW TO 1ST", "THROW HOME"),

        2,
        listOf("A force at second could get an out, but the easy force at home prevents the runner from third from scoring. There is no time for a double play on this ball.",
            "Throwing to first gets the batter out, but the runner from third can score. Take the sure force at home instead.",
            "Correct! With the bases loaded, home is a force play. Your quick throw to the catcher prevents a run."),
        "A force at home exists when every base behind the runner is occupied. The best play still depends on timing.", "Force plays", 4
    ),
    GameScenario(
        3, "Two-Out Grounder", "Shortstop", 2, setOf(2),
        "Two outs, runner on second. You cleanly field a routine ground ball and have plenty of time to throw out the batter.",

        listOf("THROW TO 1ST", "THROW HOME", "CHASE THE RUNNER"),

        0,
        listOf("Correct! A routine out at first ends the inning; no run can score on a third out that is a force out at first.",
            "The easy out is at first. A throw home would be unnecessary and risky.",
            "The batter can reach first while you chase a runner who is not forced."),
        "With two outs, prioritize the sure third out.", "Outs awareness", 1
    ),
    GameScenario(
        4, "Hit the Cutoff", "Center field", 1, setOf(1),
        "A single drops into center. The runner from first is trying for third. Your cutoff infielder is lined up between you and third base.",

        listOf("HIT THE CUTOFF", "THROW HOME", "RUN TOWARD THE MOUND"),

        0,
        listOf("Correct! A strong throw through the cutoff allows a quick relay and helps prevent extra bases.",
            "There is no play at home. That long throw takes the defense out of position.",
            "Running inward wastes time and lets the runners advance."),
        "Hitting the cutoff keeps a defender involved and can stop the trail runner from advancing.", "Cutoffs and relays", 3
    ),
    GameScenario(
        5, "Tag and Go", "Runner on third", 1, setOf(3),
        "You are on third with one out. A high fly ball is hit deep to right field. The outfielder settles under it. Your coach tells you to tag.",

        listOf("TAG UP, THEN GO HOME", "LEAVE BEFORE THE BALL IS TOUCHED", "RUN TOWARD 2ND"),

        0,
        listOf("Correct! Touch third until the catch is made, then sprint home on the coach's signal.",
            "Leaving before the outfielder first touches the ball risks an appeal out if the ball is caught.",
            "Running toward second is the wrong direction and gives up the scoring opportunity."),
        "A runner can advance after a caught fly ball once the fielder first touches the ball; watch your coach and the throw.", "Baserunning", 4
    ),
    GameScenario(
        6, "Cover the Bag", "Second base", 0, setOf(1),
        "A runner takes off from first on the pitch. Your coach's defensive call assigns YOU to cover second; the shortstop is backing you up.",

        listOf("COVER 2ND", "RUN TO 1ST", "STAY PUT"),

        0,
        listOf("Correct! Get to the bag, find the throw, catch, and apply the tag if possible.",
            "First base is not the target of the catcher's throw on this steal attempt.",
            "Standing still leaves second base uncovered."),
        "Middle infielders should know who covers on a steal before the pitch.", "Defensive coverage", 2
    ),
    GameScenario(
        7, "Back Up Third", "Left field", 0, setOf(1),
        "The batter singles to right. The runner from first heads to third, and the right fielder makes a hard throw toward third base. You are playing left field.",

        listOf("BACK UP 3RD", "STAY IN LEFT FIELD", "RUN TO 1ST"),

        0,
        listOf("Correct! If the throw gets past third, your backup can keep the runner from scoring.",
            "A missed throw could roll away while nobody backs up third.",
            "First base is not where the dangerous overthrow is headed."),
        "You have a job on every play—even when the ball is hit away from you.", "Backing up", 3
    ),
    GameScenario(
        8, "Pitcher Covers First", "Pitcher", 1, setOf(1),
        "A hard ground ball is hit wide of first base. Your first baseman moves far to the right to field it. You have a clear path to cover first.",

        listOf("COVER 1ST", "STAY ON MOUND", "GO TO 3RD"),

        0,
        listOf("Correct! When first base is vacated, the pitcher often covers first on balls hit to the right side.",
            "The first baseman has no one to throw to at first if you stay on the mound.",
            "Third base is not involved in this routine batter-runner out."),
        "Pitchers are fielders, too. Break toward first on a grounder wide of the first baseman.", "Defensive coverage", 1
    ),
    GameScenario(
        9, "Line Drive: Freeze", "Runner on second", 0, setOf(2),
        "You are on second with no outs. The batter hits a sharp, low line drive directly toward the shortstop. You cannot yet tell if it will be caught.",

        listOf("FREEZE AND READ IT", "RUN TO 3RD", "RUN BACK TO 1ST"),

        0,
        listOf("Correct! Hold close enough to retreat to second if the line drive is caught.",
            "If it is caught, the shortstop could throw to second and double you off.",
            "You need to read the ball, not run toward an unrelated base."),
        "Line drives can be caught quickly. Read them before committing to the next base.", "Baserunning", 2
    ),
    GameScenario(
        10, "Catch the Third Out", "Center field", 2, setOf(3),
        "Two outs, runner on third. A routine fly ball is headed your way. You are standing under it with plenty of time.",

        listOf("CATCH THE BALL", "LET IT BOUNCE", "THROW YOUR GLOVE"),

        0,
        listOf("Correct! The catch is the third out. The run does not score.",
            "Letting it drop removes the easiest way to end the inning.",
            "You need to catch the ball securely, not throw equipment."),
        "With two outs on a routine fly, secure the catch rather than worrying about the runner.", "Outs awareness", 0
    ),
    GameScenario(
        11, "Caught Liner, Double Off", "First base", 0, setOf(1),
        "You catch a sharp line drive at first. The runner from first was stealing and is already far toward second, unable to get back before you touch first.",

        listOf("STEP ON 1ST", "THROW HOME", "HOLD THE BALL"),

        0,
        listOf("Correct! The runner must retouch after the catch. Touching first before they return gets the second out.",
            "There is no runner headed home.",
            "An immediate appeal at first is the easy chance for two outs."),
        "A caught line drive can create a double play when a runner leaves too early.", "Double plays", 1
    ),
    GameScenario(
        12, "Protect the Run", "Catcher", 1, setOf(1, 3),
        "Runners on first and third, one out. The runner from first tries to steal second. Before the pitch, your coach signaled HOLD because the fast runner at third is ready to break home if you throw.",

        listOf("HOLD BALL, WATCH 3RD", "THROW TO 2ND", "THROW TO LEFT FIELD"),

        0,
        listOf("Correct! You followed the team's called defense and prevented the runner on third from taking a free run.",
            "Against this specific first-and-third play, the throw can invite an easy run.",
            "An unnecessary throw into the outfield risks extra bases."),
        "First-and-third plays are team-specific. Follow the call and understand why it was made.", "Game awareness", 0
    )
).map { original ->
    // Rotate answer positions so players cannot earn points by always tapping A.
    val shift = (original.id * 2 + 1) % 3
    original.copy(
        options = (0..2).map { original.options[(it + shift) % 3] },
        feedback = (0..2).map { original.feedback[(it + shift) % 3] },
        correct = (0..2).first { (it + shift) % 3 == original.correct }
    )
}
