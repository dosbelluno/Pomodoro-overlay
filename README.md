# Pomodoro-overlay

A small, always-on-top Pomodoro timer for macOS. Set your focus time, break time, and number of cycles, then fold the dial into a compact timer while you work.

![Timer and monthly calendar with sample focus history](docs/preview.png)

## Install

1. Download the universal ZIP from the [latest release](https://github.com/dosbelluno/Pomodoro-overlay/releases/latest).
2. Unzip it and move **Pomodoro-overlay.app** to **Applications**.
3. Open the app and click **Start focus**.

The download supports Apple Silicon and Intel Macs running macOS 13 or later. The app uses an ad hoc signature and has no Apple notarization. If macOS blocks the first launch, review the download source before choosing **Open Anyway** in **System Settings → Privacy & Security**.

## Use the overlay

- Drag the title to move the timer. Use the compact-view button to collapse it, then drag the time display to move the compact timer.
- Open **Cycle settings** to choose 1–180 focus minutes, 1–60 break minutes, and 1–24 cycles. Type a number directly, press Tab to move between fields, and press Return to save. The default is 25 minutes of focus, a 5-minute break, and 4 cycles. A three-note, 3.6-second chime marks the end of each focus period and break, including the final focus period.
- In **Cycle settings → Focus sound**, choose rain, white noise, a 220 Hz or 432 Hz tone, 40 Hz binaural audio, or Off. Set the background volume and save. The selected sound loops during focus and fades out when paused or on a break. Sound settings are saved on your Mac.
- Turn off **Cycle limit** to alternate focus periods and breaks indefinitely. Turn it on to end after the chosen number of focus periods. During a running or paused break, **Skip break** starts the next focus period immediately. In compact view, use the skip icon.
- Pause and resume with the play button. The calendar can stay open while the timer runs.
- Click the calendar to see your streak and browse previous months. Each finished focus period counts on the local date it ends. Tiles progress from apricot to peach, tangerine, and tomato coral at 1, 2, 3, and 4 or more completions. Hover over a day for its count.
- The calendar shows one English quotation on patience, practice, or perseverance per local date. All 366 selections are bundled for offline reading, including one for February 29. The [collection](Resources/DailyQuotes.json) includes the source book and any anthology credit for each entry. The book numbers identify editions in the [Project Gutenberg catalog](https://www.gutenberg.org/ebooks/).
- Your session and history are saved on your Mac. A streak can continue across month and year boundaries.

## Binaural audio

With stereo headphones, **40 Hz binaural** sends 320 Hz to the left ear and 360 Hz to the right, with quiet white noise underneath. The difference between these two pitches can be perceived as a beat. The separate 220 Hz and 432 Hz options each play one steady pitch.

The binaural preset draws on a laboratory study that measured an EEG response and reported performance differences under certain listening conditions. Evidence that binaural beats reliably improve sustained attention in everyday work remains inconclusive. [Melnichuk et al. (2025)](https://pmc.ncbi.nlm.nih.gov/articles/PMC11799511/) and [Robison et al. (2022)](https://pubmed.ncbi.nlm.nih.gov/33978805/).

## Build from source

Use a Mac with the Swift 6 toolchain and the macOS SDK installed.

```sh
./scripts/test.sh
./scripts/build.sh
open build/Pomodoro-overlay.app
```

The build also writes a universal ZIP and its SHA-256 checksum to `build/`.
