<p align="center">
  <img src="docs/img/banner.png" alt="Farm Game title in ASCII art, with the game's crops below it" width="820">
</p>

<p align="center">
  A small farming game that runs in your terminal, written in Free Pascal.<br>
  Plant seeds, watch them grow in ASCII, harvest, sell, and buy rarer seeds…<br>
  and maybe find the legendary <b>Crystal Rose</b>.
</p>

<p align="center">
  <a href="https://gabrielverite.com/farm-game/"><b>Play in the browser</b></a> ·
  <a href="https://github.com/In-Veritas/farm-game/releases/latest"><b>Download</b></a> ·
  <a href="#how-to-play">How to play</a> ·
  <a href="#building-from-source">Build</a>
</p>

Farm Game was one of my first projects in college. It brings together things
I love: plants and botany, farming games, and ASCII art. I wrote it in Pascal
using Lazarus, and years later I came back to it to fix its bugs, add saving
and make it playable in the browser.

<p align="center">
  <img src="docs/img/opening.gif" alt="The game's opening: the Farm Game title appears line by line, then 'Press any key to start!' blinks" width="480">
</p>

## The farm

<p align="center">
  <img src="docs/img/farm.png" alt="Screenshot of a farm with nine plots in different growth stages, the item bag, gold and the play timer" width="820">
</p>

Your farm has nine plots in a 3×3 grid. Crops grow in real time and are
animated as they grow. On the right are your items, your gold and the play
timer. The game keeps running while you type, so your crops keep growing
too.

<p align="center">
  <img src="docs/img/demo.gif" alt="Animation: a strawberry is planted, grows in a few seconds, is harvested and sold" width="820">
</p>

## How to play

Type a command and press <kbd>Enter</kbd>. You can type the name or its number:

| Command | # | What it does |
|---|---|---|
| `plant` | 1 | Plant a seed: type its name (`strawberry`), then a plot as `x,y` (`1,3`) |
| `harvest` | 2 | Harvest one ready plot (`2,2`) or every ready plot (`all`). Harvesting also gives you 1–3 seeds |
| `sell` | 3 | Sell all your crops (seeds are kept) |
| `buy` | 4 | Open the store. Choose a product, then a quantity or `max` |
| `quit` | 5 | Save and leave the farm |

You start with three strawberry seeds and no gold. Strawberries are quick and
cheap. The other crops take longer to grow but sell for much more.

<p align="center">
  <img src="docs/img/crops.png" alt="Growth stages of each crop: strawberry 8 s, corn 30 s, watermelon 3 min, mango 2 min, passionfruit 5 min and the hidden Crystal Rose" width="560">
</p>

<p align="center">
  <img src="docs/img/store.png" alt="The store, listing five seeds and their prices" width="820">
</p>

### The Crystal Rose

> *There's a rumor going around of a Crystal Rose that only the most skilled
> farmers manage to find…*

The game doesn't tell you how to find it. Try growing different crops at the
same time.

<details>
<summary>Spoiler: what the rose looks like, and your reward</summary>
<br>
<p align="center"><img src="docs/img/secret.png" alt="ASCII art of the Crystal Rose" width="360"></p>
<p>Once you've found it, the title screen changes for good: the title turns from yellow to green and the farm's six crops sway below it.</p>
<p align="center"><img src="docs/img/title-cleared.png" alt="Colored Farm Game title with six crops below it" width="480"></p>
</details>

## Saving

The game **saves automatically every 60 seconds** of play. The text
`autosaved` appears briefly next to the timer. It also saves when you `quit`.

- The save is a small text file, `farmgame.sav`, in the same folder as the game.
- The next time you start, the game asks whether to **continue** (`C`) or
  start a **new game** (`N`). The timer continues from where you left off.
- Crops only grow while the game is running, so nothing is lost while it is closed.
- The game writes the save to a temporary file first, so closing it during a
  save can't corrupt your progress. If the file is damaged, the game says so and
  starts a new game instead of crashing.
- Finding the Crystal Rose finishes the game and deletes the save.

## Running

**In the browser:** play it at
[gabrielverite.com/farm-game](https://gabrielverite.com/farm-game/). It's the
same game, compiled to JavaScript. Your farm is saved in the browser.

**On your computer:** get the latest version from the
[releases page](https://github.com/In-Veritas/farm-game/releases/latest):

- **Windows:** download `farmgame.exe` and double-click it, or run it from a terminal.
- **Linux:** extract `farmgame-linux-x86_64.tar.gz` and run `./farmgame` in a terminal.

The game needs a terminal of at least **100 × 32** characters.

## Building from source

The project is a single Pascal program, `farmgame.lpr`, with a Lazarus project
file, `farmgame.lpi`.

**With Lazarus:** open `farmgame.lpi` and press <kbd>Shift</kbd>+<kbd>F9</kbd>, or from a terminal:

```sh
lazbuild farmgame.lpi                              # native build
lazbuild --os=win64 --cpu=x86_64 farmgame.lpi      # Windows build (needs win64 FPC units)
```

**With Free Pascal only:**

```sh
fpc -O2 -Cr -Co farmgame.lpr
```

### Browser version

The browser version is built from the same `farmgame.lpr` with
[pas2js](https://wiki.freepascal.org/pas2js), which compiles Pascal to JavaScript:

```sh
python3 web/build.py --pas2js /path/to/pas2js    # writes web/dist/
```

- `web/crt.pas` replaces the terminal `crt` unit. It draws the screen in a
  100 × 34 character grid on the page and reads the keyboard.
- A browser can't pause while it waits for a key or a delay. `web/build.py`
  finds every routine that waits and compiles it as `async`, with `await` at
  each call. The game code itself doesn't change.
- Saves go to the browser's `localStorage` instead of a file. The only code
  that differs between the two versions is in the `{$IFDEF PAS2JS}` blocks.

To try it locally, open `web/dist/index.html` in a browser.

### Release options

Release builds use `-O2` and remove debug symbols. They keep range and overflow
checks on, so a bug stops the game with an error message instead of corrupting
memory.

## Changes in 2.2

- Farm Game can be played in the browser, built from the same source with pas2js.
- Fixed the input area scrolling the whole screen in terminals narrower than 108 columns.

## Changes in 2.1

- After you find the Crystal Rose, the title screen is shown in color, with
  animated crops below it. The game remembers this in a small
  `farmgame.won` file next to the game.

## Changes in 2.0

- **Timer:** the timer and crop growth use real elapsed time. Before, they
  stopped while you typed and lost time during animations.
- **Input:** typing no longer blocks the game, so the clock and animations keep running.
- **Saves:** autosave every 60 s, save on quit, and a continue / new game choice at startup.
- **Crashes:** fixed crashes from invalid input (coordinates outside the farm,
  letters where numbers were expected, unknown store items).
- **Store:** a negative quantity no longer gives you gold, and large purchases
  no longer overflow the price.
- **Crystal Rose:** fixed a case where it could never appear.
- **Smaller fixes:** "harvest all" shows the right message, and plots redraw
  correctly after a harvest.
- **CPU:** the game no longer uses 100 % CPU while idle.
- **Renamed:** the game is now called **Farm Game**.
