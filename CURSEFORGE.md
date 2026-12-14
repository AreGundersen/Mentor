# Mentor

**An all-in-one leveling helper for new WoW Forever players.** Mentor detects your class and spec and tells you what to do next: which talent to take, which gear to wear, how to play your spec, and what to do with the loot you don't need.

Every Mentor window uses WoW's own window frames and tabs, so it looks like part of the game.

## Talents
- Your next talent point is marked with a gold **NEXT** frame in the talent window.
- A strip above the talent window shows where your **next 5 points** go, with talent icons, ranks and the level for each point.
- The **full build** lists every level from 10 to 60 with the talent to put that point in and the rank it reaches.
- Every spec follows a published level-by-level leveling order (mostly the Mobalytics WoW Forever guides). Druids can pick Feral DPS or Feral Tank. Balance is updated for the November 25 rework.
- Switch spec in the Mentor window whenever you like. With **dual spec**, Mentor switches along with your talents and remembers the spec you picked for each set.

## Gear
- **Arrows on bag items** (Blizzard bags and Bagnon): green = upgrade, yellow = upgrade at a higher level, red = worse. A red cross marks items you can't use.
- **Tooltips start with what to do:** "Equip", "Equip at level 24" or "Keep - upgrade for <your other spec>", followed by how much better or worse the item is for each of your specs.
- See exactly which stats change, and what each stat does for you.
- **Where to get upgrades** ("Find more" next to "Upgrades in your bags", or `/mentor upgrades`): a panel beside the Mentor window with the dungeons for your level that have better gear for your spec, best first, and which boss drops it. Rewards from the dungeons' quests are included (only your faction's, and not the ones you have done).
- **From vendors:** gear you can simply buy, with who sells it and where (zone and map coordinates). Includes the new WoW Forever quartermasters (Darkspear Raiders, Ratchet, Booty Bay, Gadgetzan, Everlook and more), with the price and the reputation you need compared with yours.
- **Auction house:** search the auction house (also through Auctionator) and Mentor lists the results that are upgrades for you, best first, with the price.
- When you enter a dungeon, Mentor names the best gear for you in it and who drops it.
- Rings and trinkets are compared with both of the ones you wear.
- Chat alert when you loot an upgrade, the best quest reward marked when you hand in a quest, and Need or Greed marked on group loot rolls.

## Where next? and reminders
- **Journey tab:** zones and dungeons for your level and faction, and professions that suit your class. Each dungeon shows its upgrades for you and the **quests to pick up before you go in**, with who gives them and where.
- **Quest turn-ins:** when you are in a zone where finished quests can be turned in, Mentor says how many and to whom.
- **Weapons tab:** every weapon type your class can learn, which you already know, and which weapon master teaches the rest.
- **Reputation tab:** your factions, how far you are, what each faction gives you, and quartermaster gear that is an upgrade for you with the reputation it needs.
- **Spells tab:** new spells and new ranks as you level. Open your class trainer once and Mentor shows the **rank and price** of each (your reputation discount included), which ones your spec should train ("Train now!") and which are optional, and what training costs right now.
- **Reminders** (on by default): new spells at your class trainer when you level up, low ammo, Soul Shards or reagents (Ankh, runes, Arcane Powder, Blinding Powder, Fish Oil and more) when you leave town, almost broken gear, professions that need a trainer, empty bag slots, **bags almost full** (with the junk and auction items you carry), and a weapon skill far below its maximum.
- **Dungeon tips:** a short tip about the dungeon and your role when you enter one, the best gear for you in it, and the quests for it you haven't picked up.
- **Mob warnings:** the mob tooltip says when a mob is elite or far above your level, and how many of it you have killed.
- **Help tips:** what to do when you die, and where to log out for rested XP.
- **Words tab:** what aggro, pull, CC, wipe, OOM and other words in group chat mean.

## Sell advice (optional)
Needs the **Auctionator** addon. Off by default: turn it on under Settings or with `/mentor sell on`.
- Tells you whether an item is worth **selling on the auction house**, **disenchanting** or **just vendoring**, based on Auctionator's prices (the 5% AH cut is included).
- Items worth money get a gold coin or disenchant icon in your bags.
- Potions, food and other things you use, and reagents for your professions, say "Keep".

## Life log, Level pace, Auto vendor, One-key fishing and Mana warning
Life log is on (its window stays closed until you click "Life log" in the Mentor window). The others are off by default: turn them on under Settings. The small windows use WoW's own window frame, like the big Mentor windows.
- **Level pace** (`/mentor pace on`) - a small window with your XP, XP per hour, time to level, kills to level, how many kills your rested XP lasts, and how much XP your finished quests give when you hand them in ("= level!" when that is enough to level up). Time and kills to level already count those quests.
- **Auto vendor** (`/mentor vendor on`) - sells your grey items and repairs your gear when you open a vendor (hold Shift to skip once). A small window shows the value of your junk and your lowest durability. `/mentor keep <item>` keeps a grey item from being sold. Sell junk, Repair and selling "Just vendor it" gear each have their own switch in Settings. Fishing poles and other profession tools are never sold.
- **Fill quiver** (hunters, on by default) - at a vendor that sells your ammo, one click buys exactly what fits in your quiver or ammo pouch.
- **Life log** (the "Life log" button, or `/mentor log`) - your character's story: kills, deaths, gold, loot, fish caught, crafting, professions, consumables, reputation, travel, groups and more, plus damage, healing, interrupts and your best fights (from WoW's damage meter), for the session, this character and all your characters, and a graph of your gold over time. Coming from the LifeLog addon? Keep it installed for one login: Mentor copies all your LifeLog data (LifeLog itself is not changed), then you can disable LifeLog.
- **Mana warning** (`/mentor mana on`) - a small box with your mana and a big LOW MANA / OUT OF MANA warning with a sound, and optionally a message to your group. Set the levels with `/mentor mana low 30` and `/mentor mana critical 10`.
- **One-key fishing** (`/mentor fishing on`) - press one key to cast Fishing and the same key to reel in. Starting equips your fishing pole (your weapons come back when you stop, or when a fight starts), and with no lure on the pole the key puts your best lure on first (switch that off right in the window - small pools aren't worth a lure). The window shows your skill with the lure bonus, your rank, the lure's time left, whether your skill is enough for the zone you are in and where to fish instead, and catches per hour; hover it for what you caught and what it is worth. Auto loot is on, the sound is turned up and music, ambience and NPC talk are muted while you fish (switch "Only splash" in the window), and your settings come back when you stop.

## Professions
- Next to the profession window: **which of your recipes make you an upgrade**.
- **What to craft to level up** each profession, from Wowhead's WoW Forever leveling guides, also in the Journey tab. If you don't have the recipe yet, Mentor says where it comes from: the vendor who sells the pattern, or the trainer who has it (not every trainer teaches everything), and what to craft meanwhile.
- **Where the trainers are**: when your skill is stuck at its cap, Mentor names a trainer for the next rank, with the place and map coordinates. For Cooking, First Aid and Fishing it names the Expert book and the Artisan quest instead.
- **Your materials and tools**: what you carry for your recipes, what you can craft right now that still gives skill, and which profession tools you have or are missing (and where to get them).
- **Worth selling:** Mentor remembers the prices you see on the auction house and lists the crafts that sell for more than their materials cost, beside the profession window and in the Journey tab.
- **Best enchant (enchanters):** item tooltips show the best enchant for that item and your spec, which one you can make, and a better one you can learn. In the trade window, an item put in "Will not be traded" shows the best enchant for each spec of the other player's class.

## How to play
- Rotation, 1 mob, 2 mobs, 3+ mobs, pet and "in trouble" advice for every spec, including Feral Tank.
- The advice changes as you learn new abilities.
- **Proc alerts:** when something procs (Shadow Trance, Clearcasting, Maelstrom Weapon, Overpower ...), a big icon under your character and/or a glow on the button to press. Try it with `/mentor procs test`.
- New abilities by level, your racials and ready-made macros (place them with one click).

## Settings
Everything can be turned on or off in the Settings window (`/mentor settings`), including "Tooltip details" for shorter tooltips. Your settings are remembered for all your characters.

## Commands
- `/mentor` - show or hide the window
- `/mentor settings` - settings
- `/mentor sell on|off` - sell advice
- `/mentor details on|off` - explanations in tooltips
- `/mentor pace on|off|reset` - Level pace window
- `/mentor vendor on|off` - Auto vendor
- `/mentor log` - Life log window (`/mentor lifelog off` turns it off)
- `/mentor mana on|off|low|critical` - Mana warning
- `/mentor fishing on|off` - One-key fishing window; `/mentor fish` starts / stops fishing, `/mentor fish key <KEY>` picks the key, `/mentor fish lure` switches lures on / off
- `/mentor journey` - zones, dungeons and professions for your level
- `/mentor weapons` - weapon skills and weapon masters
- `/mentor rep` - your factions and what they give you
- `/mentor words` - what the words in group chat mean
- `/mentor upgrades` - where to get upgrades: dungeons, quests and vendors
- `/mentor weights` - your own stat weights for the spec (also Settings > Stat weights)
- `/mentor trainer` - what Mentor read at your class trainer (ranks and prices)
- `/mentor enchant` - what the best-enchant tooltip sees (for enchanters)
- `/mentor version` - which Mentor version you have
- `/mentor procs test` - show an example proc alert
- `/mentor tour` - the short tour again
- `/mentor bug` - report a bug

## Found a bug?
Click **Report bug** in the Mentor window (or type `/mentor bug`). Mentor collects all the details, and you paste them into the bug report form on GitHub: https://github.com/AreGundersen/Mentor/issues

## Support Mentor
Mentor is free and made by one player. If it helps you level, you can support it with the **Donate** button on this page or at https://buymeacoffee.com/AGundersen. Thank you!
