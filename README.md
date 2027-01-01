# Git Atlas for the Omarchy bar

A widget for the Omarchy shell that shows what needs you in [Git Atlas](https://github.com/Anoerak/git-atlas), a Git client with a commit graph, pull requests and an inbox, and a card with its graph, changes, pull requests and inbox.

![The widget in two states above the four tabs of the card: Graph, Changes, Pulls and Inbox](preview.png)

## What it shows

- In the bar, the Git Atlas glyph. It is dim while the app is not running. When the app runs it gets an amber dot and the number of things that need you.
- While something is going on, a pill with the most urgent activity: a stopped rebase or merge, a push, checks running on a pull request. A second activity shows as an icon and a count.
- A click opens a card with the repository, a status line, the activities and four tabs: Graph, Changes (stage, unstage, a commit box with Amend), Pulls and Inbox (Done, Mute).
- A right click on the widget starts Git Atlas.

Keys in the card: arrows or `j` and `k` move, `h` and `l` or Tab change tab, `1` to `4` pick a tab, Space stages or unstages, Return opens the row in Git Atlas, `a` and `A` stage and unstage all, `c` opens the commit box, `d` and `m` mark an inbox thread done or mute it, `r` goes to the next repository, Esc closes. A right click on a row opens its menu.

## Requirements

- Omarchy with its Quickshell shell. It was written for Omarchy 4.6.
- The Git Atlas app. It writes the feed the widget reads and does every change the widget asks for. Without it the widget stays dim.
- `wl-copy`, for the Copy entries of the menus. Omarchy has it.
- `sh`, `timeout` and `head` from coreutils, which read the feed. Omarchy has them.

## Install

1. Install the app. On Arch and Omarchy, download the package for your machine, `x86_64` or `aarch64` (Arch Linux ARM, Omarchy on a Mac), from the [releases](https://github.com/Anoerak/git-atlas/releases). The release page and the [Downloads page](https://anoerak.github.io/git-atlas/downloads.html) show the SHA-256 checksum of each file; check the file against it, then install it:

   ```
   echo '<checksum>  git-atlas-<version>-<arch>.pkg.tar.zst' | sha256sum -c
   sudo pacman -U git-atlas-<version>-<arch>.pkg.tar.zst
   ```

   The packages are not signed, so the checksum is the check. Releases up to 1.1.0 hold no package for aarch64.
2. Add the plugin and put it on the bar:

   ```
   omarchy plugin add https://github.com/Anoerak/git-atlas-omarchy.git --enable
   ```

   In a terminal it asks where on the bar the widget goes; beside the clock is the default.

Git Atlas has a setting for the widget (Settings, Notifications, Bar widget). Switched off, the widget goes from the bar.

## Update and remove

```
omarchy plugin update anoerak.git-atlas
omarchy plugin disable anoerak.git-atlas
omarchy plugin remove anoerak.git-atlas
```

Removing the plugin leaves the app in place. To remove the app too: `sudo pacman -R git-atlas`.

## What it does and does not do

Omarchy plugins run inside the shell process without a sandbox, so here is everything this one touches.

- It reads one file, `feed.json` in Git Atlas's state folder (`~/.local/state/git-atlas/`, or `$XDG_STATE_HOME/git-atlas/`). The app writes it. It holds no token, and the plugin never writes to it. A `FileView` only watches the file; the plugin reads it by running `sh` with `timeout` and `head`, and only when it is a regular file, at most 4 MiB of it. A bigger file, a pipe, a device or a folder is not a feed, and the widget stays dim. It runs that command again every half minute, in case a change went unseen.
- For every change (stage, commit, Done, Mute, start) it asks the running app through the app's D-Bus actions, by running `gapplication action dev.gitatlas.GitAtlas <action>` with fixed arguments. `gapplication launch` starts the app.
- Copy entries run `wl-copy`.
- It makes no network request of its own and writes no file. Only `https` addresses are passed on to the app, which opens them.

## Languages

The card follows the language Omarchy is set to: English, Danish, German, Spanish, Finnish, French, Icelandic, Italian, Japanese, Korean, Dutch, Norwegian, Brazilian Portuguese, Russian, Swedish and Simplified Chinese. The translations are machine made.

## Source and licence

The source is the folder `apps/linux/shell/anoerak.git-atlas` of [Anoerak/git-atlas](https://github.com/Anoerak/git-atlas). This repository holds a copy of it for each release. Report problems and ask for changes on the issues of that repository. MIT licence, see `LICENSE`.
