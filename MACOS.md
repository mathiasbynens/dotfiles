# What `.macos` does, and what to keep

Audit for macOS 27 on Apple silicon, December 2026. Line numbers refer to the original script, before it was trimmed: `git show 6ff4530:.macos`.

`.macos` now contains only the **Keep** settings below.

**How sure this is:** the script was not run. "Not on this Mac" means the app or file was checked and is absent. Other "obsolete" or "probably ignored" verdicts come from general knowledge of macOS and are untested on version 27.

Verdicts: **Keep** (useful), **Choose** (personal taste), **Drop** (obsolete or irrelevant), **Avoid** (risky or wrong for you).

## Avoid

| Lines | What it does | Why not |
|---|---|---|
| 69 | Removes the "are you sure you want to open this?" prompt | Weakens protection against downloaded malware |
| 298–301 | Skips disk image verification | Corrupt or tampered images open unchecked |
| 82 | Stops macOS closing idle apps | Uses more memory for little benefit |
| 164–167 | Sets English and Dutch, `en_GB`, euros, metric | Your Mac is set to German (`de_DE`) |
| 173 | Sets time zone to Brussels | Your Mac is on America/Los_Angeles |
| 204 | Computer never sleeps | Drains battery, contradicts line 198 |
| 210 | Turns hibernation off | You lose open work if the battery runs out |
| 213–217 | Deletes the sleep image and locks an empty file in its place | Breaks hibernation and persists until you unlock the file by hand |
| 336 | No warning before emptying Trash | Easy to lose files |
| 425 | Deletes Dock database files | Resets layout; Launchpad no longer exists |
| 582–619 | Limits Spotlight results and rebuilds the whole index | Hides documents and images from search; reindexing is slow |
| 885 | Uses a third-party IP block list for Transmission | Old, unmaintained source over plain HTTP |

## Keep

| Lines | What it does |
|---|---|
| 55–60 | Save and print dialogs open expanded |
| 63 | New documents save to disk, not iCloud |
| 103–115 | No auto-capitalize, smart dashes, double-space period, smart quotes or autocorrect |
| 146 | Tab moves between all controls in dialogs |
| 155 | Holding a key repeats it instead of showing accents (you lose the accent popup, relevant for German) |
| 158–159 | Very fast key repeat (1 and 10) |
| 268 | Show all file extensions |
| 271–274 | Finder status bar and path bar |
| 280 | Folders sort first |
| 283 | Search the current folder by default |
| 295–296 | No `.DS_Store` files on network and USB drives |
| 342 | Show the `~/Library` folder |
| 405 | Spaces stay in a fixed order |
| 682 | Secure Keyboard Entry in Terminal |
| 734–737 | TextEdit uses plain text and UTF-8 |
| 782 | Photos doesn't open when a device is plugged in |

## Choose

| Lines | What it does | Note |
|---|---|---|
| 29 | Less transparency | May need Full Disk Access for your terminal |
| 32 | Green text highlight | |
| 35 | Medium sidebar icons | |
| 38 | Scrollbars always visible | |
| 42, 45, 52 | Fewer and faster window animations | |
| 76 | Show control characters in text views | |
| 128–136 | Tap to click, bottom-right right-click | Easier to set in System Settings |
| 139 | Turns off "natural" scrolling | Already off on your Mac |
| 149–152 | Ctrl + scroll to zoom the screen | May need Full Disk Access |
| 186–201 | Restart after power loss; display and sleep timers | Set what you like in System Settings |
| 228–234 | Screenshots: Desktop, PNG, no shadow | Only the no-shadow line differs from defaults |
| 248–251 | Finder can be quit; no Finder animations | |
| 255–262 | New windows open Desktop; drives show on Desktop | |
| 277 | Full path in Finder window title | |
| 286 | No warning when changing a file extension | |
| 289–292 | Instant spring-loaded folders | |
| 304–306 | Open a window when a drive mounts | |
| 309–329 | Desktop icon size, spacing, grid and labels | Can fail if the setting doesn't exist yet |
| 333 | List view by default | |
| 353–356 | Expand panes in Get Info | |
| 363–378 | Dock: 36 px icons, scale effect, minimize into app icon | |
| 389–396 | Faster Dock and Mission Control | |
| 408–419 | Dock hides instantly, no recent apps | |
| 450–457 | Hot corners | |
| 626 | Terminal uses UTF-8 only | Default already |
| 629–673, 685 | Solarized Dark in Terminal, no line marks | |
| 698 | Don't offer new disks for Time Machine | |
| 708–718 | Activity Monitor layout and sorting | |
| 744 | QuickTime auto-plays | |
| 802–815 | Chrome: no swipe-back, system print dialog | Chrome is installed |

## Drop

| Lines | What it did | Why |
|---|---|---|
| 26 | Mute the startup sound | Intel-era setting; use System Settings → Sound |
| 66, 79, 88 | Printer app, window resume, Help Viewer tweaks | Little or no effect today |
| 97 | Host details on the login screen | Rarely useful on a personal Mac |
| 100 | Disable Notification Center | System Integrity Protection (on here) should block it |
| 142 | Bluetooth audio quality | Probably ignored |
| 170 | Language menu on login screen | Only useful with several keyboard languages |
| 224–225 | Password after sleep or screen saver | Probably ignored; use System Settings → Lock Screen |
| 183, 189 | Lid wake, restart on freeze | Default or unsupported |
| 238, 241 | Font smoothing and HiDPI modes | For old non-Retina screens |
| 339 | AirDrop on unsupported Macs | For very old Macs |
| 345 | Show `/Volumes` | Only needed if you browse there in Finder |
| 348–349 | Remove Dropbox checkmarks | Dropbox not on this Mac |
| 399–402, 728 | Dashboard | Dashboard no longer exists |
| 428–429 | Simulator shortcuts | Xcode not on this Mac |
| 464–546 | All Safari settings | Safari's preferences are sandboxed, so these are probably ignored; set them in Safari |
| 507, 751–754, 725, 731, 740–741 | Hidden debug menus | Mostly gone |
| 553–571 | Mail settings | Sandboxed; set them in Mail |
| 691 | iTerm quit prompt | You use Ghostty instead of iTerm |
| 688 | Import iTerm color theme | Same |
| 701 | Disable local Time Machine backups | `tmutil` no longer lists this command |
| 757–775 | Software update settings | Probably ignored; use System Settings. Updates are on by default |
| 789–795 | Messages settings | Probably ignored |
| 822 | GPGMail | Not set up here |
| 829–830 | Opera | Not on this Mac |
| 837–840, 854 | SizeUp and Spectacle | Not on this Mac; `brew.sh` installs Rectangle instead |
| 847 | Sublime Text settings | Not on this Mac |
| 861–884, 886–889 | Transmission | Not on this Mac |
| 896–921 | Twitter and Tweetbot | Apps discontinued |

## Housekeeping lines

| Lines | What it does |
|---|---|
| 7–13 | Closes settings and keeps `sudo` active while the script runs |
| 72 | Rebuilds the "Open With" menu; run only if it shows duplicates |
| 615–619 | Part of the Spotlight block above |
| 927–950 | Force-quits affected apps, **including Terminal**; save your work first |
