# ScoreBar

A [Steamodded](https://github.com/Steamodded/smods) / Lovely mod for **Balatro** that adds a HUD bar during rounds, showing how close your currently highlighted hand is to beating the current blind.

It is derived from [DVPreview](https://github.com/DivvyCr/Balatro-Preview), but reworked to avoid "spoiling" the hand's exact final score. Instead of revealing the full result, it preserves the surprise of hands that end up scoring far above the blind requirement.

---

## How it works

- The mod simulates the score of the highlighted hand in real time.
- It calculates a **guaranteed minimum** score and a **possible maximum** score.
- It compares those values against the current blind chip target.
- It displays the result as a 3-segment bar in the HUD:
  - **light yellow** = guaranteed progress
  - **dark yellow** = possible but not guaranteed progress
  - **grey** = remaining unmet portion
  - **green** = the blind is guaranteed to be beaten

In practice, the bar quickly tells you whether the current hand:

- **is not enough yet**,
![alt text](screenshots/image.png)

- **might be enough** depending on variable effects,
![alt text](screenshots/image-1.png)

- or **will definitely clear** the blind.
![alt text](screenshots/image-2.png)

---

## Notes

- The bar is only shown in relevant blind gameplay contexts.
- If there are face-down cards or jokers that prevent a reliable simulation, the result is hidden.
- The preview updates automatically when you change highlighted cards, hand order, or joker order.

---

## Requirements

- [Steamodded](https://github.com/Steamodded/smods)
- [Lovely](https://github.com/ethangreen-dev/lovely-injector)