# ShopFilter

Pick one thing for the Balatro shop to sell, and every shop slot sells only that. Only Spectral packs, only Jokers, only Tarot cards, and so on.

## What it does

Choose a **category** in the config:

| Category | The shop sells |
|---|---|
| Normal | The usual shop (the mod does nothing) |
| Packs | Only packs, of the **pack kind** you choose: Any, Buffoon, Arcana, Celestial, Spectral or Standard |
| Jokers | Only Jokers |
| Tarots | Only Tarot cards |
| Planets | Only Planet cards |
| Spectrals | Only Spectral cards |
| Playing cards | Only playing cards |

- **Normal shop layout.** The card row, the voucher and the two pack slots stay where they always are; every slot sells your pick.
- **Card categories** (Jokers, Tarots, Planets, Spectrals, Playing cards): the card row sells 2 of them and rerolls as usual. The two pack slots also hold one each. You can buy those, but like packs they don't come back when you reroll.
- **Packs:** the card row sells packs of your chosen kind and rerolls them, and the pack slots only roll that kind.
- **Overstock** adds a card-row slot of whatever the shop sells.
- **Vouchers stay** in every category. Vouchers that can't do anything are left out of the run (for example Tarot Merchant, or Magic Trick unless the shop sells playing cards).
- **Skip tags that would put Jokers in the shop** (Uncommon, Rare, Foil, Holographic, Polychrome, Negative) are left out unless the category is Jokers. Tags that open a pack still appear.
- Everything outside the shop works as normal: Judgement, Riff-raff, Cartomancer, packs from tags.
- The guaranteed Buffoon pack in the first shop follows your pick.

## Installation

1. Install [Steamodded](https://github.com/Steamodded/smods) 1.0.0~BETA-1620a or newer, and [Lovely](https://github.com/ethangreen-dev/lovely-injector).
2. Download the latest release, unzip it, and put the folder in your `Mods` folder:

```
Mods/
  ShopFilter/
    ShopFilter.lua
    ShopFilter.json
    config.lua
    localization/
      en-us.lua
```

3. Pick your category in Mods, ShopFilter, Config, then start a new run. The pack kind can only be changed when the category is Packs.

Settings are read when a run starts and saved with it, so changes apply to your next new run. Works on any deck and stake.

## License

MIT
