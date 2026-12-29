# Mosslet

**Raise a pixel pet in the corner of your Mac.** Plant a pear while the egg warms up, catch a fish on your first break, and come back in three days to see what your pet grew into.

**[Download Mosslet for Mac ↓](https://github.com/KitCJX/Mosslet/releases/latest/download/Mosslet.dmg)** · macOS 14 or later · Apple silicon and Intel · No Xcode required

[Install](#install-on-mac) · [How to play](docs/playing.md) · [Festivals](#festival-surprises) · [Field guide](docs/adventures.md) · [CLI and HTTP API](docs/interfaces.md) · [ภาษาไทย](README.th.md)

![A juvenile grows into a Berry Bunny, walks, eats a leaf, plays ball, takes a bubble bath and falls asleep beside a visitor](docs/images/mosslet.gif)

*The preview speeds up a day. In the game, time passes even with the lid closed. Your pet is safe while you’re away.*

## Install on Mac

1. [Download Mosslet.dmg](https://github.com/KitCJX/Mosslet/releases/latest/download/Mosslet.dmg) and double-click it in Downloads. If you’re on the [release page](https://github.com/KitCJX/Mosslet/releases/latest), choose **Mosslet.dmg** under **Assets**.
2. Drag **Mosslet** onto the **Applications** folder in the disk image. Eject the Mosslet disk in Finder.
3. Open **Applications → Mosslet**. Look for the leaf in the menu bar. Mosslet runs without a Dock icon.

**First launch.** Mosslet 2.2 is ad hoc signed and hasn’t been notarized by Apple. If macOS says it can’t verify the developer, close the alert. Only if you trust this download, go to **System Settings → Privacy & Security**, find the message about Mosslet and click **Open Anyway**. Confirm when prompted. Stop if macOS reports damage or malware. See [Apple’s guide to opening apps safely](https://support.apple.com/en-us/102445).

If the small house is hidden, click the leaf and choose **Show Corner Home**. Drag the **Mosslet** title to move the house. Use **−** to tuck it away.

Mosslet starts in English. Switch to Thai under **Leaf menu → Language → ไทย**. The app remembers your choice. The [terminal and local API](docs/interfaces.md#display-language) default to English independently.

## Your first five minutes

<img src="docs/images/corner-home-en.png" width="360" alt="The corner house has a globe for Explore, a question mark for help, a book for Home, and Feed, Play and Clean buttons">

1. **While the egg hatches**, click the globe to open **Explore → Today**. Open today’s parcel. In **Garden**, choose **Plant Sun pear**, then **Water the soil**. This cuts the remaining wait in half.
2. **After one minute**, choose **Feed → Leaf** or **Feed → Berry**. Click the book to see **Home**. Feed, Play and Clean each refill one of the three bars.
3. **Catch your first fish.** Open **Explore → Games → Cast a line**. Choose **Pull → Rest → Pull → Rest → Pull**. Rest releases tension, so this sequence safely lands a fish.
4. **Claim your first reward.** Return to **Today → Collect chapter reward**. When an orange dot appears by Garden, pick the pears. Collect the next reward and use two pears in **Kitchen → Make Pear pie**.

**Already filled the bars?** Follow the [nine-chapter walkthrough](docs/playing.md#all-nine-chapters) to build a boat, visit the moon and hatch a companion. The **?** button on the little house gives advice for your pet’s current age.

![Fishing, digging for crystals, playing Echo and stirring moon jam](docs/images/rounds.gif)

*All four games save after every turn. [Learn the rules and rewards](docs/adventures.md#how-to-win-a-round).*

## Festival surprises

**New in Mosslet 2.2** · Your pet dresses up for 16 occasions, including the anniversary of your family’s first egg.

![A Tea Bear sends up hearts, a bunny hops among painted eggs, an otter splashes in a floral shirt, a finch dances in the snow and a crowned axolotl watches fireworks](docs/images/festivals.gif)

*Valentine’s Day, Easter, Songkran, Christmas and New Year, in order. [Watch all 16 animations](docs/festival-gallery.md).*

- **Try one now.** Open **Explore → Festivals → Preview → Songkran**. Use **Replay** to see the splash again. The little house stays on today’s date.
- **Keep an outfit.** On the day itself, click **✦** in the little house. After hatching, solve the clue with Feed, Play or Clean. Every generation can wear what you find.

[Check the calendar and open your wardrobe](docs/festivals.md) · [Play from the CLI or API](docs/interfaces.md#festival-outfits)

## What will your pet become?

The egg hatches at **1 minute**, your pet becomes a juvenile at **24 hours**, and its adult form settles at **72 hours**. Try one experiment on your first generation.

- **Raise a Tea Bear.** Spend most of the first three days in Meadow and serve more Leaf meals than Berry meals. Check the totals in **Journal**.
- **Give it a fishing specialty.** Win two fishing rounds before adulthood and keep Tide ahead of the other skills. Check **Explore → Field notes** to see the forecast.
- **Start a family when you’re ready.** An adult can stay with you indefinitely. In **Family**, preview two possible mates. **Start generation** brings home a new egg and records both parents in the family tree.

There are [six animals and nine specialties](docs/adventures.md#shape-the-next-generation), giving 54 adult combinations. Color, eyes and markings can pass down independently.

## Play from Terminal

The app, bundled CLI and optional HTTP server share one local save. After installing in Applications, try these commands. The first three commands show your pet, today’s goals and the festival wardrobe. The last one plays with your pet.

```sh
/Applications/Mosslet.app/Contents/Helpers/mosslet status
/Applications/Mosslet.app/Contents/Helpers/mosslet world today
/Applications/Mosslet.app/Contents/Helpers/mosslet world festivals
/Applications/Mosslet.app/Contents/Helpers/mosslet play
```

Keep a house visible to see the reaction, or play entirely from the shell. The [CLI and API guide](docs/interfaces.md) covers installing the short `mosslet` command, JSON, and continuing a round over a Unix socket. Only the HTTP server and interface tests require Python 3.9+.

## Living on your desktop

Both windows share one animation clock. **Reduce Motion** in macOS Accessibility settings keeps the art still. With both windows hidden, a ten-minute test of version 2.1 recorded zero scene draws and zero game timer callbacks. The small house averaged **0.79% of one CPU core** on an M4 MacBook Air. See the [measurements and test conditions](Benchmarks/README.md).

**Updating?** Choose **Quit Mosslet** from the leaf menu and stop the optional HTTP server. Replace the old app in Applications and reopen it. Your pet lives separately in `~/Library/Application Support/Mosslet/garden.json`. See [backups and upgrades](docs/playing.md#backups-and-upgrades).

## Build from source

If you want to change the game, use Xcode with Swift 5.9 or newer and the macOS SDK.

```sh
git clone https://github.com/KitCJX/Mosslet.git
cd Mosslet
./Tools/build-app.sh
open build/Mosslet.app
```

[Playing guide](docs/playing.md) · [Recipes, trips and evolution](docs/adventures.md) · [Development and tests](docs/development.md) · [Performance](Benchmarks/README.md) · [คู่มือภาษาไทย](docs/playing.th.md)
