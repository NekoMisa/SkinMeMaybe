<img src="assets/SkinMeMaybe.png" width="104" align="right" alt="Misa holding a rolled hide">

# Skin Me Maybe

**A skinning reminder for WoW Forever** · v1.2.1 · by Misa

Looted a wolf, pulled the next pack, and forgot the leather? Skin Me Maybe gives you a quick reminder once you're out of combat and have moved away. It never targets, loots, or skins anything for you.

[**Download Skin Me Maybe v1.2.1**](https://github.com/NekoMisa/SkinMeMaybe/raw/refs/heads/main/downloads/SkinMeMaybe-1.2.1.zip)

## Install

1. Close WoW Forever and extract the ZIP linked above.
2. Copy the `SkinMeMaybe` folder into `World of Warcraft\_forever_\Interface\AddOns\`.
3. Check that the file path ends in `AddOns\SkinMeMaybe\SkinMeMaybe.toc`.
4. Enable **Skin Me Maybe** on the AddOns screen. Once in game, use `/mskin test` outside combat to preview the banner and chime.

No other addons are required. If you cloned the repository, place `SkinMeMaybe.lua` and `SkinMeMaybe.toc` directly in `AddOns\SkinMeMaybe\`.

## How reminders work

Leave a looted creature targeted or under your pointer until the game shows **Skinnable**. The addon skips red skill warnings and watches each confirmed corpse separately. The default reminder distance is **10 yards** from where you looted or first noticed the corpse.

If you're in combat, the reminder waits. Several corpses can share a single banner. Click **Ignore** to dismiss the displayed group immediately. Other pending reminders stay active. The rest of the banner lets clicks pass through, and the banner fades after five seconds.

## Settings

Open **Settings → AddOns → Skin Me Maybe** or type `/mskin` outside combat. Choose a tracking mode, adjust the distance with the slider or the + and − buttons, and toggle the chime. Preview shows a sample alert. Clear reminders dismisses the banner and forgets pending corpses. Defaults restores Auto, 10 yards and sound on.

[Read the changelog](CHANGELOG.txt)

## Commands

Settings are saved per character. You can also use `/skinmemaybe` in place of `/mskin`.

| Command | What it does |
| --- | --- |
| `/mskin` | Open the settings menu. |
| `/mskin status` | Show tracking status, distance and sound in chat. |
| `/mskin help` | List commands. |
| `/mskin test` | Preview a reminder outside combat and try the Ignore button. |
| `/mskin 15` | Set the distance to 15 yards. Use any whole number from 5 to 40. |
| `/mskin sound` | Toggle the chime. It uses the game's sound effects channel and starts enabled. |
| `/mskin clear` | Dismiss the banner and clear all pending reminders. |
| `/mskin auto` | Enable tracking only on characters with Skinning. This is the default. |
| `/mskin on` | Enable tracking even if profession detection fails. |
| `/mskin off` | Disable tracking and clear reminders. |

## Limitations

- A corpse can be missed if WoW stops exposing its tooltip before the addon confirms it. The addon cannot check whether you have a skinning knife.
- Someone else may skin a corpse after it leaves your sight. You might still get a reminder.
- Distance is approximate. Where WoW hides coordinates, the addon estimates movement from speed, so circling or doubling back can count toward the threshold.
- Tracking expires two minutes after confirmation and resets on death or leaving the world.

## Testing and feedback

Run `lua tests/reminder.lua` from the repository root with Lua 5.3 or 5.4. The tests simulate WoW events and UI interactions. In-game verification is still needed.

[Report a bug](https://github.com/NekoMisa/SkinMeMaybe/issues) with your client version, what you looted, and whether you were in combat or inside an instance.
