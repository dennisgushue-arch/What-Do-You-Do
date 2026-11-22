# WHAT DO YOU DO? — GODOT 3D TOUCHSCREEN CONTROLS

## 1. Main Goal

Create a realistic, exciting baseball game for children ages 8–14 that teaches baseball decision-making through gameplay.

The game should feel like playing baseball, not answering questions.

## 2. Choose Your Position

Before starting, the player selects a defensive position.

Initial positions:
- Third Base
- Shortstop
- Second Base
- First Base

Additional positions will be added as development progresses.

## 3. Camera View

Use a 3D over-the-shoulder camera positioned behind the player's character.

The player should see:
- The batter
- The baseball
- Nearby fielders
- Base runners
- The baseball diamond

We will compare this with a first-person camera during testing.

## 4. Fielding the Baseball

For the first prototype:

- The pitcher delivers the ball.
- The batter hits a ground ball toward the player.
- The player's character automatically fields the ball.
- Base runners move during the play.
- The player must decide where to throw.

Manual fielding controls may be added later.

## 5. Throwing Controls

Once the player fields the ball, large touchscreen target markers appear over the available throwing destinations.

For the Third Base Challenge:

- FIRST BASE
- SECOND BASE
- HOME PLATE

The child taps a target to throw.

The player should not need to read multiple-choice questions.

Targets must be large enough to tap comfortably on an Android phone.

## 6. Throwing Animations

When the child selects a target:

1. The character begins a throwing animation.
2. The baseball travels toward the selected base.
3. The receiving fielder attempts the catch.
4. Base runners continue moving.
5. The game determines whether runners are safe or out.
6. The scoreboard updates.

The game should not automatically award an out just because the player selected the best base.

## 7. Coach's Corner

After the play finishes, Coach's Corner appears.

The coach explains:
- Whether the decision was a good baseball choice.
- Why the decision made sense.
- Whether a better option was available.
- What the player should remember for next time.

Feedback should be positive, concise, and age-appropriate.

The coach should evaluate the quality of the decision separately from the outcome.

## 8. Replay and Next Play

After Coach's Corner, display two buttons:

REPLAY — Repeat the situation and try a different decision.

NEXT PLAY — Continue to another baseball situation.

The child should also be able to skip the coaching explanation.

## 9. Controls We Will NOT Build Initially

To keep the first prototype manageable, we will postpone:

- Virtual movement joystick
- Manual catching
- Manual throwing strength
- Complex camera controls
- Multiplayer
- Advanced player customization

These features can be evaluated after kids enjoy the core gameplay.

## 10. First Prototype Acceptance Test

Situation: One out, runner on first, routine ground ball to third.

The prototype must:

1. Show the baseball being hit toward third.
2. Animate the third baseman fielding it.
3. Let the child tap first, second, or home.
4. Animate the chosen throw.
5. Show believable runner and fielder movement.
6. Display the play's actual outcome.
7. Show appropriate Coach's Corner feedback.
8. Allow the child to replay the situation.

## 11. Design Principle

PLAY FIRST. LEARN THROUGH THE ACTION.

Every screen and control should support that principle.

Our objective is to make a baseball game kids voluntarily want to play while improving their baseball IQ.
:::