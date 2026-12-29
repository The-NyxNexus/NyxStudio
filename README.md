# NyxStudio

A World of Warcraft HUD designed for every spec, plus your own cast bar, resource bars, class pips, buff bars and cooldown trackers, and art or 3D models anywhere on screen, all in one window.

NyxStudio is one half of the **NyxNexus** suite. Its sister addon, [NyxKnacks](https://github.com/The-NyxNexus/NyxKnacks), adds small everyday helpers. Each works on its own, and together they share the `/nyx` hub.

## Download

Get NyxStudio from [CurseForge](https://www.curseforge.com/wow/addons/nyxstudio) or the CurseForge app. Files on this page are kept in step with each release.

The download holds three folders, all needed in `World of Warcraft\_retail_\Interface\AddOns`:

- **NyxStudio**: the addon.
- **NyxStudio_Index**: the searchable list of game models and textures for the viewers. It loads only when you search.
- **NyxStudio_ResourceArt**: the painted, animated pip art (36 designs) and the art for the designed HUDs.

## Features

### What makes it different

- **A HUD designed for every spec.** 40 of them, each with its own look: The Blood Well, Two Breaths, The Storm Glass, Moonlight and Roses and more.
- **Vengeance Soul Fragments as pips.** The game hides this count from addons in combat. NyxStudio still shows it, with any pip art you like.
- **Blood Bone Shield as pips.** One pip for each stack, or half as many pips that overcharge for the second half. The Blood Well HUD also has a painted bone shield that gains and loses a bone with every stack.
- **A Souls bar for Devourer Demon Hunters.**
- **Painted, animated pips.** 36 designs that fill, empty and glow, sorted by class and theme, and the art can follow your hero talents.
- **Liquid fills.** Health or power as liquid in a bar or a round glass: Dreamgrove, Galaxy, Constellations, Snap Crackle Pop, or your own color with mix-ins and glitter.
- **A cast bar that shows everything you use.** It fills out from the center around a round, ringed spell icon, and it also shows instant casts, potions and instant heals, so you know they went off.

### Nyx HUD

- Designed: a compact block with your resource, main attacks, procs, defensives, stops and crowd control, and a matching cast bar. Small, Regular or Large, anywhere on your screen.
- Rows: a plainer HUD of simple rows, starting from Luxthos's Cooldown Manager layouts (luxthos.com), where you pick when each part shows.
- A short guide sets up either one. Your other trackers for that spec rest while a HUD is on and come back when you take it off.

### Cast bar, resource bars and pips

- Cast Bar: a round or square spell icon with a painted ring, two-color or animated fills, a 3D model inside the bar and a painted backing. One for all your characters or one for each spec, with import and export.
- Resource Bars: health, power and class resources with painted frames, liquid fills, 25 animated painted fills, 3D model backgrounds, and pictures layered in front or behind. A bar can change its appearance and glow during your spec's big cooldown.
- Pip Studio: Combo Points, Holy Power, Runes, Essence, Chi, Arcane Charges, Soul Shards, Maelstrom Weapon, Soul Fragments and Bone Shield as pips in a row, an arch, a circle or your own shape. In the preview, drag a pip to reposition it and pull its corner to resize it. Use the painted gallery, the game's own pips rebuilt, or pictures from the game.

### Abilities and buffs

- Abilities: as many icon groups as you like, for all specs or just one. Icons can turn gray on cooldown, wait until you can cast them, glow softly while ready, show the game's proc glow, burst into flames with the Blaze glow (your color, your size), play cast animations, and show their seconds only near the end.
- Buffs: every buff of your class in one grid. Each can stay with the game, be an icon, or be a NyxStudio bar that keeps working in combat.
- Borders: nine edges, round or square, and 14 painted rings, for every icon.

### Art

- Themes: art or a 3D model placed anywhere on screen, such as crests, banners and glows.
- Textures and Models: browse the game's textures, atlases and 3D effects, save favorites and send one to a tool.

### Moving things around

- Move Mode (bottom left of the window): drag anything NyxStudio shows and pull a handle to size it.
- Pieces snap to each other, to the game's action bars, unit frames and minimap, and to a grid. Groups move and size several pieces as one.
- Every change shows at once and saves as you go. A short tour is offered the first time you log in (/nyx tour runs it again).

### Good to know

- In combat, the game hides some numbers from addons in some content. NyxStudio shows what the game allows and does not guess the rest.
- Works with the default interface. With ElvUI, a "Match ElvUI appearance" option styles the bars to match.
- If you also use another addon that styles or moves the Cooldown Manager's buff bars (such as Cooldown Manager Centered), use one or the other for those bars.

## Using it

Type `/studio` to open NyxStudio, or `/nyx` for the NyxNexus hub. A short tour is offered the first time you log in.

## Support

NyxNexus addons are free. If you'd like to say thanks, you can leave a tip on [Ko-fi](https://ko-fi.com/nyxnexus). It's entirely optional.

## Bugs and ideas

Please leave a comment on the [CurseForge page](https://www.curseforge.com/wow/addons/nyxstudio), or open an issue here. A copy of the error (BugSack, or NyxKnacks' Demystify tab) helps a lot.

## Credits

NyxStudio includes these libraries, each under its own license (included in the download):

- LibStub, by Kaelten, Cladhaire, ckknight, Mikk, Ammo, Nevcairiel and joshborke (public domain)
- LibEditMode, by Adrian L Lange (p3lim)
- LibSerialize, by Ross Nichols (MIT License)
- LibDeflate, by Haoqian He (zlib License)

The Nyx HUD's rows start from Luxthos's Cooldown Manager layouts (luxthos.com/wow/retail/cooldown-manager), shared freely for players to import. Thank you, Luxthos!

Thanks to all of these authors. Naming them here is a credit only; they have not reviewed or endorsed NyxStudio.

## A note regarding the artwork

Some pieces and designs were drafted with AI assistance, then hand-adjusted and animated with tools made for this addon.

## License

NyxStudio is free to download and use for your own play. All rights reserved: no permission is given to copy, modify, redistribute or republish it without the author's written permission. See [LICENSE](LICENSE). The libraries in `NyxStudio/Libs` keep their own licenses, found in their folders.
