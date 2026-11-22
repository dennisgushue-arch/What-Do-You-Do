# What Do You Do? — Godot First 10 Plays

**Version:** Prototype design 1.0  
**Target:** Android touchscreen, youth baseball ages approximately 9–13  
**Purpose:** Replace quiz-style responses with interactive baseball action and brief post-play Coach's Corner feedback.

## Core game loop

1. Child chooses a defensive position; the prototype may begin with a preset position per play.
2. The game shows outs, occupied bases, and a brief natural-language cue (not a question).
3. A pitched/hit ball and runners move on screen. Automatic catching/fielding is acceptable in the first prototype.
4. Child taps the base or highlighted teammate/action to choose a play.
5. The game animates the choice and resolves the result using ball travel time, runner position/speed, catch and throw timing, and applicable force/tag rules.
6. **Coach's Corner** appears **after** the action, with a one-line assessment and one or two sentences explaining the decision. The user can tap **Replay** or **Next Play**. Long coaching is optional.

**Decision-grading principle:** Judge the *decision* from the visible information, separately from the *result*. A good choice can fail if the runner beats the throw. Avoid guaranteed double plays merely because the child tapped a preferred target. Never call a situationally reasonable alternative "wrong" just because it wasn't optimal.

## First 10 playable situations

### Play 01 — Third-Base Double Play
- **Player:** Third baseman | **Outs:** 1 | **Runners:** First
- **Action:** Routine grounder to third; second baseman covers second, first baseman stays home, ample time for the force at second.
- **Target options:** Second / First / Home.
- **Best read:** Throw to second for the lead force and an opportunity for a relay to first. This is a **chance** for an inning-ending double play, not a guarantee.
- **Second → Coach's Corner:** "Great read! With one out, you went after the lead runner and gave your team a chance to turn two." If only one out occurs: "The decision was right; the relay just wasn't in time."
- **First → Coach's Corner:** "You took a sure out at first. Good baseball—but with second covered, the double-play chance was worth considering."
- **Home → Coach's Corner:** "No runner was coming home. Look for a force at second or the easy out at first."
- **Outcome variables:** Runner speed, exchange, second-to-first relay, throwing accuracy.

### Play 02 — Get the Third Out
- **Player:** Shortstop | **Outs:** 2 | **Runners:** Second
- **Action:** Cleanly fielded routine grounder; easy throw to first before the batter-runner arrives.
- **Target options:** First / Third / Home.
- **Best read:** First for the inning-ending third out.
- **First → Coach's Corner:** "Smart and simple. With two outs, the sure out at first ends the inning."
- **Third → Coach's Corner:** "The runner at second isn't forced to third. Take the reliable out at first."
- **Home → Coach's Corner:** "A throw home creates risk without an obvious play. Get the batter at first."
- **Outcome variables:** Throw time and batter-runner speed; no runs score if the third out is on the batter-runner before first.

### Play 03 — Bases Loaded, Force at Home
- **Player:** Third baseman | **Outs:** 1 | **Runners:** First, second, third
- **Action:** Sharp but manageable grounder; runner from third is slow enough that a quick, accurate throw to the catcher can beat them home. Catcher is visibly on the plate.
- **Action options:** Throw home / Step on third / Throw first.
- **Best read:** Home to stop the run through a force out (with this specific timing).
- **Home → Coach's Corner:** "Great awareness. With the bases loaded, home is a force. You stopped the run." If throw arrives late: "The idea made sense, but the runner beat the ball."
- **Third → Coach's Corner:** "That's also a force out and can be a smart fallback. Here, you had time to stop the runner at home."
- **First → Coach's Corner:** "You can record an out at first, but the runner from third can score. Check the play at home first."
- **Outcome variables:** Distance to third, runner lead/speed, catcher timing; do not count an out at home without the catcher controlling the ball on the plate before the runner.

### Play 04 — The Middle-Infield Turn
- **Player:** Second baseman | **Outs:** 0 | **Runners:** First
- **Action:** Firm grounder to second; shortstop is clearly covering second; enough time for a possible double play.
- **Target options:** Second / First / Home.
- **Best read:** Second for the lead force and possible shortstop relay to first.
- **Second → Coach's Corner:** "You knew where the force was and started the double-play attempt. Nice work." If one out only: "You made the right read; sometimes the runner beats the relay."
- **First → Coach's Corner:** "Getting the batter is useful, but the force at second gave you a chance to erase the lead runner first."
- **Home → Coach's Corner:** "Nobody is headed home. Get the force at second or the out at first."
- **Outcome variables:** Shortstop placement, feed speed, relay speed, runner speed.

### Play 05 — Pitcher Covers First
- **Player:** Pitcher | **Outs:** 1 | **Runners:** First
- **Action:** Grounder pulls first baseman far off the bag toward the first-base line; first baseman gathers the ball and is ready to flip it.
- **Action options:** Cover first / Stay on mound / Run toward second.
- **Best read:** Sprint to first to take the flip from the first baseman.
- **Cover first → Coach's Corner:** "Perfect teamwork! When the first baseman fields it away from the bag, the pitcher covers first."
- **Stay → Coach's Corner:** "Your teammate has the ball but no one covering first. Pitchers are fielders too!"
- **Second → Coach's Corner:** "The immediate out was at first. Cover that bag before the batter gets there."
- **Outcome variables:** Pitcher's first step, runner speed, flip accuracy. The runner from first may advance depending on other fielders.

### Play 06 — Right-Field Cutoff
- **Player:** Right fielder | **Outs:** 1 | **Runners:** Second
- **Action:** Single to right; runner rounds third toward home. The ball is deep enough that the cutoff infielder is visibly in position for a faster, controlled relay home.
- **Target options:** Cutoff fielder / Home / Second.
- **Best read:** Hit the cutoff fielder, who decides whether to relay home based on the runner.
- **Cutoff → Coach's Corner:** "Great teamwork. The cutoff gives the defense a quick relay and helps control extra bases."
- **Home → Coach's Corner:** "You tried to stop the run. From this depth, the cutoff was the stronger route; a long throw is harder to control."
- **Second → Coach's Corner:** "The scoring threat was headed home. Find the cutoff between you and the plate."
- **Outcome variables:** Fielder's arm strength, ball depth, runner speed, relay exchange. Reaching home first is not guaranteed.

### Play 07 — Left Fielder Backs Up Third
- **Player:** Left fielder | **Outs:** 0 | **Runners:** First
- **Action:** Single to right; runner tries for third, right fielder throws to third, and the left fielder is away from the initial hit.
- **Action options:** Back up third / Stay in left field / Cover first.
- **Best read:** Move behind third to stop an overthrow.
- **Back up third → Coach's Corner:** "Awesome hustle! Even when the ball is hit away from you, backing up a throw can save a run."
- **Stay → Coach's Corner:** "Don't become a spectator. Get behind third in case the throw gets away."
- **First → Coach's Corner:** "The dangerous throw is headed to third. That's where your backup matters."
- **Outcome variables:** Left fielder's arrival time, overthrow probability, runner speed. If throw is caught cleanly, the backup movement is still correct.

### Play 08 — Catch the Third Out
- **Player:** Center fielder | **Outs:** 2 | **Runners:** Third
- **Action:** Routine fly ball to center; player is already under it, with no difficult wall/sun conditions.
- **Action options:** Catch / Let it bounce / Try an unnecessary early throw.
- **Best read:** Secure the catch to end the inning.
- **Catch → Coach's Corner:** "You kept it simple. With two outs, that catch ends the inning!"
- **Bounce → Coach's Corner:** "A routine catch was your easiest third out. Secure the ball before worrying about the runner."
- **Early throw → Coach's Corner:** "Finish the catch first. Once you record the third out, the runner doesn't matter."
- **Outcome variables:** Catch timing/catch success. This is a simple fundamentals play; avoid using too many obvious-choice situations in later levels.

### Play 09 — Double Off the Runner
- **Player:** First baseman | **Outs:** 0 | **Runners:** First
- **Action:** Catch a line drive; the runner who was moving toward second is clearly off first and cannot return in time if the fielder touches the bag.
- **Action options:** Touch first / Throw second / Hold ball.
- **Best read:** Touch first before the runner returns, doubling them off on an appeal.
- **First → Coach's Corner:** "Heads-up baseball! After the catch, the runner must retouch first. You turned one out into two."
- **Second → Coach's Corner:** "The runner needs to return to first, not advance to second. Go right to the bag."
- **Hold → Coach's Corner:** "Great catch, but there was a second out waiting at first."
- **Outcome variables:** Runner distance from first and time to return. Do not credit a second out when runner beats the fielder back.

### Play 10 — Protect Home on First-and-Third
- **Player:** Catcher | **Outs:** 1 | **Runners:** First, third
- **Action:** Runner from first steals second. Before the pitch, team signals **HOLD** because the runner at third is prepared to break home on a throw. The pitch is caught normally.
- **Action options:** Hold and watch third / Throw second / Throw toward third.
- **Best read:** Follow the pre-pitch HOLD call, keep the ball, and guard home.
- **Hold → Coach's Corner:** "Great situational awareness. You protected the run and followed the team's call."
- **Second → Coach's Corner:** "The throw might get the steal, but with a runner waiting at third it could cost a run. Know the first-and-third call."
- **Third → Coach's Corner:** "Keep the ball under control unless there's a clear play. An unnecessary throw creates another chance to advance."
- **Outcome variables:** Runner break timing, catcher release, defense call. This is strategy-dependent and should not be taught as a universal rule to always hold.

## Coach's Corner UI guidance

- Show **after** the full play resolves, never before the player's decision.
- Compact default: coach portrait/icon + headline + maximum two short sentences.
- Optional **Why?** expands to a replay showing runner paths and expected throw timing.
- Distinguish **Smart Decision / Safe Alternative / Better Option Available / Risky Choice** rather than simply Right / Wrong.
- For younger players, use spoken coaching later if budget permits; text-only is fine for the first prototype.
- No unearned XP claims: proposed scoring still needs design and playtesting.

## Godot build order when the CPU is ready

1. Open and validate the existing `game3d/BaseballField.tscn` scene and camera placement.
2. Implement **Play 01 only**: ground ball to third, automatic fielding, tap second/first/home, travel animation, and result.
3. Add Coach's Corner for Play 01 including the correct-decision-but-unsuccessful-relay variant.
4. Test with children before implementing Plays 02–10.
5. Add scenarios incrementally using shared rules and scenario data, not ten separate hard-coded minigames.

## Known design questions / tests

- Can children clearly identify the bases and player they are controlling on a small phone screen?
- Does a tap need a larger invisible hit target than the rendered base?
- Do children prefer one-tap automatic throws or an aim-and-release gesture? Start with one tap.
- Does post-play coaching feel too much like a test? Allow immediate skip and replay.
- Can a child distinguish a sound decision from a lucky result without feeling unfairly judged?

**Status:** Design blueprint only. This file does not implement any mechanics, prove 3D compatibility, or validate realism in-engine.
