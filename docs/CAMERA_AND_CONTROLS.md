# WHAT DO YOU DO? — 3D CAMERA AND CONTROLS

## Prototype 1: Third Base Challenge

### 1. Camera System
- Start in first-person view at third base, facing the pitcher and batter.
- Show the baseball field, pitcher, batter, and nearby players.
- Keep the camera steady during the pitch.
- Follow the approaching ground ball with a small, smooth camera movement.
- After fielding, allow the camera to follow the selected throw.
- Test an over-the-shoulder camera if first-person visibility is inadequate.

### 2. Before the Pitch
Display:
- Player position: Third Base
- Number of outs: 1
- Runner on first base
- Game score and inning

The player sees the situation before the pitcher throws.

### 3. Fielding
- Pitcher delivers the baseball.
- Batter hits a ground ball toward third.
- The third baseman automatically fields the ball.
- No joystick or manual catching controls in Prototype 1.

### 4. Touchscreen Throwing Controls
After fielding, display three clearly labeled targets:

**THROW TO 1ST**

**THROW TO 2ND**

**THROW HOME**

The player taps a target to make the throw.

Only one selection is permitted per attempt.

### 5. Play Outcomes

**Throw to Second**
- Third baseman throws to second.
- Second baseman records the force out.
- Second baseman relays to first.
- Batter is retired for a double play.
- Inning ends with three outs.

**Throw to First**
- Batter is retired at first.
- Runner advances to second.
- Two outs recorded.

**Throw Home**
- No runner is attempting to score.
- The throw is unnecessary.
- Runners may advance.
- Coaching feedback explains the mistake.

### 6. Player Feedback
After each play:
- Show the animated outcome.
- Explain the decision.
- Award points for good baseball decisions.
- Offer a replay option.

### 7. Accessibility
- Large touchscreen targets.
- Clear text and high contrast.
- No countdown timer initially.
- Optional sound effects.
- Controls suitable for younger players.

### 8. Prototype Success Criteria
The prototype is successful when:
- A player understands the situation before the pitch.
- The ball visibly approaches the third baseman.
- The player can select a throwing target.
- The selected throw is animated.
- The result matches the baseball situation.
- The player understands why the decision worked or failed.

### Future Development
- Manual fielding
- Additional defensive positions
- More complex game situations
- Adaptive difficulty
- Season Mode integration
- Personalized AI coaching