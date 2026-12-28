# Tumble Tails

**[Download the Windows playtest · 64-bit ZIP, 376 MiB](https://github.com/Arkist5/TumbleTails/releases/download/v0.1.0-playtest.1/Tumble-Tails-Windows-x64.zip)** &nbsp; · &nbsp; [Release notes and checksum](https://github.com/Arkist5/TumbleTails/releases)

Choose **Extract All**, open the extracted folder, then double-click **Tumble Tails.exe**. The game runs offline without an installer, a GitHub account or Godot. This is an unsigned playtest build.

![Tumble Tails](godot/front/splash.png)

Steal a well-fed hamster king, outrun an angry baker or put a friend through a cake wall. Tumble Tails is a physics brawler for **one or two local players**. Share a screen or use individual cameras. Add bots for up to eight animals in party matches.

## First night on the couch

- **Royal Rumpus.** Pick **Play**, choose your animals and continue. Use the shoulder buttons to find **Royal Rumpus**. Bring their king to your crown cushion. Aim at a friend and punch to pass him. They can hold grab to catch.
- **Adventure.** Choose your crew and open the map. Start on the bakery roof. Ring both bells, pick up the cake and run back to the van. Each of the six chapters has three stars, a costume and a Hard version. The sixth, The Big Shake, is newer than the Playtest 1 download.
- **Practice.** Open **How to play** and press **X** on a controller or **F** on the keyboard. Try six lessons or put a friend in the other corner for free sparring.
- **Highlights.** When a reel is available at the results, press **Y** on a controller or **E** on the left keys. Press **X** or **F** in the reel to save a clip.

| Royal Rumpus | Sharkbait Bay |
| --- | --- |
| ![Two players line up a pass across the chocolate river](docs/royal-rumpus.jpg) | ![The Islander sets sail under a pirate flag](docs/sharkbait-bay.jpg) |
| **Practice ring** | **Trophy room** |
| ![Mochi held up for an overhead throw](docs/practice-ring.jpg) | ![A flying trophy on its turntable](docs/trophy-room.jpg) |

## Controls

A second player can join at animal selection using another controller or the other half of the keyboard. Player numbers follow the order you join.

| Action | Xbox controller | Left keys | Right keys |
| --- | --- | --- | --- |
| Confirm or join | A | Space | I |
| Move | Left stick | WASD | Arrows |
| Run | LT | Left Shift | Right Shift |
| Jump | Y | Space | I |
| Punch or throw | X | F | J |
| Kick | A | G | K |
| Headbutt | B | H | L |
| Grab or hang on | RT | E | O |
| Block or parry | RB | X | B |
| Turn follow camera | Right stick | Q / R | U / P |
| Pause | Menu | Esc | Esc |

Hold punch through the jab and release when your paw sparkles. In Adventure, hold block beside a downed teammate to help them up.

## Running from source

The **Code → Download ZIP** archive contains the project. To play without the editor, use the [Windows download](https://github.com/Arkist5/TumbleTails/releases) at the top of this page.

Open [godot/project.godot](godot/project.godot) in **Godot 4.7.2** with Forward+ support. Allow the first import to finish, then press **F5**. The project includes the playable art and audio. No API keys, audio services or Blender installation are required to play.

From the repository root, with the Godot editor on your path, you can also run

```sh
godot --headless --path godot --import
godot --path godot
```

For the Windows and Mac exports, install the matching Godot export templates. From the `godot` directory run `GODOT=/path/to/godot sh build_game.sh` or use the export presets in the editor. The Windows preset embeds the game data in the executable.

### Testing

With Python 3 and an imported project, run a few gameplay checks in isolated save folders

```sh
python tools/test_godot.py --godot /path/to/godot --jobs 2 front_practice fight_grab adventure_flow front_menus
```

Omit the test names for the full regression suite. For a real-time match benchmark, run `godot --path godot -- bench window split levels=castle seconds=30 stalls`.

### Data and credits

Windows progress and settings live under `%APPDATA%\Godot\app_userdata\Tumble Tails Playtest`. Keep this folder when upgrading. The game writes exported clips and photos under **Tumble Tails** in the system video and picture locations when available.

Built with [Godot Engine](https://godotengine.org/license/). The Windows package contains the engine notices and the font licenses for [Lilita One](godot/front/fonts/LICENSE-LilitaOne.txt) and [Nunito](godot/front/fonts/LICENSE-Nunito.txt). Voice and sound production includes ElevenLabs. Adventure music includes instrumentals generated with OpenAI audio tools, arranged and mixed for the game. This repository includes the finished game assets and development scripts. Source recordings and service credentials are excluded.
