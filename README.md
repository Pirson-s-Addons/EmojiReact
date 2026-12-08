<p align="center"><a href="https://www.curseforge.com/wow/addons/emoji-react"><img src="https://raw.githubusercontent.com/Pirson-s-Addons/.github/main/profile/assets/readme-er-en.svg" width="100%" alt="Emoji & React"/></a></p>

<p align="center"><b>English</b> · <a href="README.es.md">Español</a></p>

<p align="center">
<a href="https://www.curseforge.com/wow/addons/emoji-react"><b>CurseForge</b></a> ·
<a href="https://github.com/Pirson-s-Addons/EmojiReact/releases/latest"><b>Download</b></a>
</p>

## Screenshots

<table>
<tr>
<td align="center" colspan="2"><img src="https://media.forgecdn.net/attachments/2164/757/reacciones-gif.gif" alt="Reactions in motion"><br><sub>Reactions in motion</sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2355/199/autocomplete-png.png" alt="Discord-style autocomplete"><br><sub>Discord-style autocomplete</sub></td>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2024/449/screenshot_1-png.png" alt="Emoji panel"><br><sub>Emoji panel</sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2024/468/screenshot_2-jpg.jpg" alt="Emojis in chat and bubbles"><br><sub>Emojis in chat and bubbles</sub></td>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2024/467/screenshot_3-jpg.jpg" alt="Reaction wheel"><br><sub>Reaction wheel</sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2024/450/screenshot_5-png.png" alt="Reactions above players"><br><sub>Reactions above players</sub></td>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2024/466/screenshot_4-jpg.jpg" alt="Your own reaction"><br><sub>Your own reaction</sub></td>
</tr>
<tr>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2024/483/screenshot_7-png.png" alt="Customize the wheel"><br><sub>Customize the wheel</sub></td>
<td align="center" width="50%"><img src="https://media.forgecdn.net/attachments/2024/484/screenshot_6-png.png" alt="Options"><br><sub>Options</sub></td>
</tr>
</table>

## What it does

**Emoji & React** brings the emojis you use every day to WoW Forever's chat and speech bubbles, and adds a **reaction wheel**: hold a key, point the mouse towards a reaction, release, and it pops up above your character for nearby players who also have the addon.

| You type | You see |
|---|---|
| `:joy:` `:heart_eyes:` `:thumbsup:` | the emoji, in chat and in the bubble |
| `:)` `:D` `<3` `xD` | the matching emoji |
| a pasted emoji (Win + .) | the emoji instead of a blank box |

| | |
|---|---|
| ![Reactions above other players](.github/screenshots/reactions.png) | ![Reaction wheel](.github/screenshots/wheel.png) |
| ![Emojis in chat and speech bubbles](.github/screenshots/bubble.png) | ![Emoji panel](.github/screenshots/picker.png) |
| ![Reactions settings](.github/screenshots/options-reactions.png) | ![Chat settings](.github/screenshots/options-general.png) |

## Features

- **Every emoji** (1,900 plus skin tones) in chat and in /say, /yell and party speech bubbles, written as `:joy:` or pasted, also in the chat of the Guild & Communities window (with its own emoji button and autocomplete). The codes are Discord's, so with a Discord ↔ guild chat bridge what you send shows up as an emoji on Discord too.
- **Discord-style autocomplete**: type `:` and a few letters (`:mon`) and a list of matching emojis shows above the chat box. Tab completes, the arrow keys or the mouse wheel choose, click to pick one.
- **WhatsApp-style emoji panel** from a button always shown next to the chat box (or only while typing, if you prefer): search in your language, categories, recently used and skin tones (right-click an emoji).
- **Reactions with their own images**, separate from the chat emojis, including PvP ones (**GG, WP, EZ, 1V1, RIP, LOL**) and Warcraft ones (**Alliance, Horde, Lordaeron, Lich King**, weapons, bomb, repair). They pop in like Fortnite emojis: bounce in, wobble and burst away.
- Classic emoticons (`:)`, `:D`, `<3`...) converted too, without touching links or URLs.
- Reaction wheel that looks and works like the game's own **Ping Wheel**: hold **the key you choose** (keyboard, combination or mouse button), point the mouse towards a reaction and release; release on the center X to cancel. Pages of 4 reactions (one per 4 reaction images), switched with the mouse wheel or a key of your choice, all of them chosen by you.
- Settings live in the game's own **Options → AddOns** panel: sizes, what to convert, the wheel key, the wheel reactions and the height of your own reaction.
- Lightweight, no libraries.

## Usage

- `/emoji` opens the settings. `/emoji wheel` opens the reactions panel. `/emoji panel` opens the emoji panel (also from the button in the chat box or its key binding). `/emoji key` chooses the wheel key. `/emoji test` shows a reaction above you.
- **Options → AddOns → Emoji & React → General**: chat and bubbles.
- **Options → AddOns → Emoji & React → Reactions**: the wheel as it looks in game. Click a slot and pick its reaction, add or remove pages, and set the key, sizes and height.
- **Other players'** reactions appear above their nameplate. If you don't use friendly nameplates, the addon turns them on only while the reaction lasts and puts them back as they were. *Hide reactions* hides other players' reactions, and then the addon never touches nameplates.

## Installation

1. Download the zip from [CurseForge](https://www.curseforge.com/wow/addons/emoji-react) or the [latest release](https://github.com/Pirson-s-Addons/EmojiReact/releases/latest).
2. Extract the `EmojiReact` folder into `World of Warcraft/_forever_/Interface/AddOns/`.
3. Restart WoW and enable the addon.

## Notes

- Messages are still sent as text (`:joy:`): players without the addon see the text, as with any emoji addon.
- **Discord ↔ guild chat bridge**: the codes are Discord's, so emojis you send in /g from WoW show up as emojis on Discord too. The other way round can't be done: Blizzard delivers whatever is written on Discord as protected text that no addon can read, so the game shows "Sent an emoji".
- **Inside dungeons and raids** Blizzard does not let addons read chat or touch speech bubbles and friendly nameplates: there are no emojis in chat or bubbles, and your group's reactions show next to their party frame instead of above them.
- Your own character has no nameplate, so your reaction is placed above the screen center. Adjust *Height above you* to your camera zoom.

## Credits

- **Reaction artwork**: **Nitiudul_04**, the addon's artist.
- Chat emojis (and the default face reactions made from them): [Twemoji](https://github.com/jdecked/twemoji) (CC-BY 4.0).
- Emoji data: [emojibase](https://emojibase.dev) (MIT).

<br/>

<p align="center"><a href="https://github.com/Pirson-s-Addons"><img src="https://raw.githubusercontent.com/Pirson-s-Addons/.github/main/profile/assets/readme-footer-en.svg" width="100%" alt="Part of Pirson's Addons. See all addons."/></a></p>
