# Jack

A small macOS menu bar toolkit: one panel of one-click tools for things macOS does not do or makes hard. The idea of a single menu bar toolkit follows [vorssaint-utils](https://github.com/vorssaint/vorssaint-utils); the code here is written from scratch and shares none of its source.

## Tools

| Tool | What it does |
| :--- | :--- |
| Keep Awake | Stops the Mac and display from sleeping: no limit, 1 hour or 2 hours |
| Mute Mic | Mutes the microphone for every app |
| Dark Mode | Switches between light and dark |
| Hide Desktop | Hides or shows the icons on the desktop |
| Clean Link | Removes tracking from the link you copied; can also run automatically |
| Plain Text | Strips formatting from what you copied |
| Pick Color | Click any pixel on screen; its hex code is copied |
| Sleep Display | Turns the screen off now |
| Eject Disks | Ejects every external disk at once |
| Empty Trash | Asks for a second click, then empties the Trash |
| Quit apps | Quit one app, all of them, or all but the front one |
| Clipboard history | The last 30 pieces of text you copied; kept in memory only |
| Ports | Shows which of your apps are listening on a port and stops them |
| Scratchpad | A note that saves as you type |

Open the panel from the menu bar icon or with Control + Option + Space.

## Install

Download `Jack-0.1.0.dmg` from [Releases](https://github.com/mkat21/Jack/releases), open it and drag Jack to Applications.

The app is not signed with an Apple developer identity. The first time, right-click Jack in Applications and choose Open. If macOS still refuses, run `xattr -dr com.apple.quarantine /Applications/Jack.app` in Terminal.

Needs macOS 14 or later. Runs on Apple Silicon and Intel.

## Permissions

Jack asks only when a button needs it: Dark Mode asks to control System Events, and Empty Trash asks to control Finder. Nothing else needs a permission.

## Build

```sh
swift test            # logic tests
./Scripts/build.sh    # build/Jack.app and build/Jack-0.1.0.dmg
```

Only the Xcode command line tools are needed.
