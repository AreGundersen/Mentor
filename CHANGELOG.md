# Changelog

Changes are collected under **Unreleased** while we work. A new version
number is only given when Are decides the release is finished (see
`RELEASING.md`).

## Unreleased
- **One-key fishing - Only splash:** music, wind / ambience, NPC talk, pet and emote sounds and the weather (rain, snow) are muted while fishing (on by default), so the splash is what you hear. Switch in the fishing window or `/mentor fish quiet`; everything comes back when you stop.
- **Your own stat weights:** Settings > Stat weights (or `/mentor weights`) lists every stat with the guide's weight for your spec; type your own and all gear scores use them (upgrades, loot rolls, quest rewards, vendor and auction upgrades, best enchant). Saved per character and spec; "Reset to default" brings the guide's weights back.
- **Hunters - Fill quiver:** at a vendor that sells your ammo, a button above the vendor window buys exactly what fits in your quiver or ammo pouch (the ammo you use, or the best one for your bow / gun that the vendor sells). Without a quiver it buys enough to carry 1,000. Switch it off in Settings > Gold > Fill quiver.
- Fix: One-key fishing's Here row said "Needs 300" in zones like Felwood even though you catch fish there from 205. It now shows how many of your bites you land ("39% landed (300)"), and "Needs 205" only when nothing can bite.

## 1.21.0 - 2026-12-07
### Fishing Update!
- **Life log - gold graph redesigned:** a dark plot with gold guide and date lines, the line with a soft glow and a fading gold fill under it, the highest and lowest point marked, a tooltip with the time and your gold where you hover, and gold now in big letters with the change (and %), the peak and the change per day.
- **One-key fishing:** lures can be switched off with the Use lures switch in the fishing window (also Settings > Put on a lure, or `/mentor fish lure`) - not worth one for a small pool with a few fish. The Lure row then says Off and there is no lure warning.
- **One-key fishing - where to fish:** "Here" says whether your skill (with the lure) is enough for the zone you are in, "Fish in" names zones that fit your skill (all of them when you hover the window).
- **One-key fishing - lure warning:** a chat message and sound when the lure has under a minute left.
- **One-key fishing - this session's catch:** hover the window for what you caught and what it is worth (auction house prices you have seen, else vendor prices).
- **Life log - fish:** fish caught is counted also with auto loot (it missed fish before), and a new "Fish caught" list shows which fish.
- **Level pace:** Rested shows how many kills it lasts, and Time / Kills to level count the quests you can already hand in ("Hand in quests" when that is enough).
- **Bags almost full reminder:** at 3 free slots or fewer, with the junk value and the number of auction house items you carry.
- Level pace: XP without the percentage (it is on To level) and Quests done as "33,450 (11)", so the rows fit the narrower window.
- Auto vendor: Sell junk, Repair and Sell "vendor it" gear are switched in Settings (under Auto vendor) instead of in the small window.
- Fix: One-key fishing missed catches when auto loot took the fish before the loot window opened, so catches and catches per hour were too low.
- The small windows (One-key fishing, Auto vendor, Level pace) use WoW's own window frame like Mentor's big windows: title in the title bar with Mentor's logo, rows in the dark inset, drawn above the action bar art. Each comes to the front, whole, when shown or clicked, so two of them never mix.
- **One-key fishing:** starting fishing mode equips your fishing pole, and your weapons come back when you stop - and when a fight starts while fishing (the pole goes back on after the fight). With no lure on the pole and one in your bags, the key puts the best lure on first. The window shows your fishing skill with the lure bonus, your fishing rank (Apprentice to Artisan), the lure's time left and catches per hour. While fishing mode is off the window is smaller (only skill and rank).
- Fix: Sell advice and Auto vendor treated fishing poles other than the basic one as "Just vendor it" gear. Every fishing pole now counts as a profession tool and is never sold.
- Fix: the Mentor window and the Life log could be drawn mixed into each other when both were open. Each window now comes to the front, whole, when you click it or open it.
- **Life log - damage and healing on WoW Forever:** read from WoW's built-in damage meter after each fight: damage done, healing done, damage taken, interrupts and dispels, records for most damage / healing / damage taken in one fight and highest DPS / HPS in a fight (fights of 10 seconds or more), and your top spells by damage and by healing. Single hits (highest hit, highest crit, highest heal) can't be tracked on Forever: the game only gives addons totals.

## 1.20.0 - 2026-11-28
- Fix: Life log listed some characters twice in the character list (once from the old LifeLog addon, once from Mentor), because WoW Forever now gives addons an empty realm name. The copies are merged and "All chars" is no longer counted double.
- Fix: Life log's "Favorite spells" counted hidden spells the game casts on you, such as "Gadgetzan" (which comes with Gadgetzan reputation) and LOGINEFFECT (#9). Only spells you cast yourself count now, and the old entries are removed.
- Life log: profession casts (Skinning, Mining, Herb Gathering, Disenchant, opening a profession, Fishing and crafting) no longer count as Favorite spells. They still count in the gathering stats and Most crafted.
- Worth selling in the profession panel: each craft is a row you can click to show the recipe in the profession window (like Level up); hover for the sell price and material cost.
- **Worth selling in the Mentor window:** the Journey tab shows, for each profession, the crafts that sell for more than their materials (hover for the full list with sell price and material cost). Open each profession window once so Mentor knows your recipes.
- **Worth selling:** Mentor remembers the prices you see when you search the auction house (per realm), and the profession panel lists the crafts you know that sell for more than their materials cost, with the profit after the auction house cut. Thread, vials, flux, spices and dyes count at the vendor price. Settings > Professions > Worth selling.
- **Dungeon quests:** in the Journey tab, each dungeon shows how many of its quests you haven't picked up, and its tooltip lists them with who gives them and where (quests in your log in green). When you enter a dungeon, Mentor names the quests for it you haven't picked up. 262 quests for the classic dungeons, from Questie's data.
- **More reagent reminders** when you leave town: Rune of Portals, Arcane Powder and Light Feathers (mage), Blinding Powder (rogue), Symbol of Divinity (paladin), Fish Oil and Shiny Fish Scales (shaman), and Soul Shards for Ritual of Summoning.
- **Trade window - best enchant for others:** when someone puts an item in "Will not be traded", a panel beside the trade window shows the best enchant for that item for each spec of their class, and whether you can make it.
- Fix: Enchanting and Engineering trainers were one rank too high too (Enchanting's Expert trainers are Hgarth and Kitta Firewind, Artisan is Annora in Uldaman); Alchemy was right.
- Profession routes rechecked against Wowhead's WoW Forever guides: Enchanting makes a Runed Truesilver Rod at 200, Leatherworking uses Rugged Armor Kit at 225, Longjaw Mud Snapper names the Horde and Alliance sellers, and Lesser Mana Oil also names Lokhtos Darkbargainer.
- **Dual spec:** switching specs switches Mentor too. A spec you click in Mentor is remembered for that set of talents only, and talents without a clicked spec are detected from their points.
- **Balance Druid build updated for the Nov 25 rework:** Starlight Wrath (was Improved Wrath), Moon and Stars (was Improved Moonfire), Improved Starfire 2/2 and Dreamstate (replaces Moonfury, levels 35-39). Moonkin Form comes at level 40, as soon as it can be learned. Restoration's Improved Moonfire is now Moon and Stars too.
- Fix: the test checklist button needed two clicks after a /reload.
- Fix: the test checklist closed when you opened the talent tree.
- **Best enchant (for enchanters):** item tooltips say which enchant is best for that item and your spec - the best one you can make, and a better one you can learn with where it comes from (trainer or the Formula). Covers every released WoW Forever enchant, including Forever's own (Greater Spellpower, Lesser Healing Power, Necklace enchants ...). Open your Enchanting window once so Mentor knows your recipes. Settings > Professions > Best enchant turns it off.
- **Full build level by level:** the full build lists every level from 10 to 60 with the talent to put that level's point in and the rank it reaches ("15  Deflection 3/5"). The level you are at is white, past levels grey; the explanation text at the top is gone.
- Fix: for recipes from skill 125 the profession panel said "Your trainer teaches it", but only Expert trainers have them (Artisan from 200). It now names the trainers who do, for example Robe of Power: "Not every trainer has it - go to Josef Gregorian - Magic Quarter, Undercity".
- Fix: Tailoring, Leatherworking and Blacksmithing trainers were one rank too high (an "Expert Tailor" like Magar only teaches up to Journeyman). Corrected from wow-professions.com's WoW Forever trainer lists, and Dalaran, Theramore and Tarren Mill trainers now only show for their own faction.
- Fix: for Cooking, First Aid and Fishing, Mentor sent you to a trainer for Expert and Artisan, but trainers only teach up to Journeyman. The profession panel and the Journey tab now say where to get them: the Expert book (Expert Cookbook, Expert First Aid - Under Wraps, Expert Fishing - The Bass and You) and the Artisan quest (Clamlette Surprise, Triage, Nat Pagle, Angler Extreme), with the NPC, place, coordinates and what you need.

## 1.19.0 - 2026-11-20
- Fix: closing the talent build with X kept it closed only until the Mentor window opened again.
- **Quest turn-in reminder:** when you are in a zone where finished quests can be turned in, Mentor says how many and names them with the NPC who takes them ("2 quests ready to turn in here in The Barrens: Conscript of the Horde (Kargal Battlescar), ..."). Settings > Reminders > Quest turn-ins turns it off.
- Fix: closing Mentor's profession panel with X keeps it closed until you open the profession window again (moving items in your bags reopened it).
- Fix: Mentor could make WoW block right-clicking bag items ("blocked from an action") after visiting the bank with a profession window open. Mentor no longer runs its code in the middle of WoW's own window handling, and no longer writes its own markers into Blizzard's frames.
- Fix: the profession panel could say "You don't know it yet" about a recipe you know (for example Earthen Vest), when the window lists the recipe twice.
- Fix: the profession panel said "Your trainer teaches it" for recipes you buy as a pattern (for example Gem-studded Leather Belt from Rikqiz in Booty Bay). It now names the vendor, or uses the game's own source text, and only says trainer when nothing else is known. Also corrected: Lesser Mana Oil is sold by Kania (Cenarion Hold), Bold Dirk and Runecloth Cuffs by Pexmit who roams Dae'gun in Mount Hyjal, and Brilliant Smallfish is a recipe from a cooking supplier.

## 1.18.0 - 2026-11-18
- **Mentor looks like part of WoW:** All of Mentor's windows use WoW's own window frame (title bar, round portrait - your class or spec icon where it fits, Mentor's logo elsewhere - dark inset): the Mentor window, Handbook, Settings, talent build, How to play, Life log, Gold graph, "Where to get upgrades", Report a bug, the vendor list and the profession panel, and the Handbook has icon tabs down its right edge, like WoW Forever's own windows, and the modern thin scroll bar. On a client without these templates, Mentor keeps its own look.
- **Handbook:** the "Spells & racials" and "Macros" buttons are one "Handbook" button that opens the panel on the tab you used last.
- **Main window:** Life log, Settings and Report bug are small icon buttons under the title bar; the spec picker shows big spec icons; stats and tips sit in dark boxes like the Handbook rows. How to play has icon tabs showing your own spell for each situation.
- Journey has headings (your professions, zones, dungeons, professions for you) instead of a tag on every row. Dungeons show where they are and how many upgrades they have; **click a dungeon** to see all its upgrades in "Where to get upgrades" ("Show all" goes back). Long texts are in the tooltip, and the level column has room from the border.
- **Auction house panel:** click an upgrade to search for it on the auction house; the panel keeps the upgrades from all your searches while the auction house is open.
- Factions: each row says what the next standing gives; hover for what every standing gives (perks and quartermaster gear); progress bars are all the same thickness.
- Test builds (+dev) have a test checklist for the developer (`/mentor check`); players never see it.
- **Dungeon upgrades on the way:** when you enter a dungeon, the tip names the best gear for you in it and who drops it ("Look out for: [Cruel Barb] from Edwin VanCleef (+40%)").
- **Upgrades on the auction house:** search the auction house (also through Auctionator) and a small Mentor panel next to it lists the results that are upgrades for you, best first, with the buyout price. Setting "Auction upgrades" under Gold.
- **New: Factions tab** (`/mentor rep`): your factions with their standing and a progress bar, one short line on what each faction gives you (hover for the details) (cities, the goblin towns, Timbermaw, Argent Dawn and more), and quartermaster gear that is an upgrade for you with the standing it needs - also from quartermasters you haven't met yet.
- **Profession window:** two new parts in Mentor's panel - "Your materials" (what you carry for your recipes, and the recipes that still give skill that you can craft right now) and "Tools" (Mining Pick, Skinning Knife, Blacksmith Hammer, Arclight Spanner, enchanting rods, fishing pole: which you have, which are missing and where to get them). A missing tool for a gathering profession also shows in the Journey tab.
- **Weapon skill reminder:** when the skill for the weapon you hold is far below its maximum (after switching weapon type), Mentor tells you and to fight easy mobs for a while. Setting "Weapon skill" under Reminders.
- **Trainer prices for all your characters:** the class trainer list is shared by your characters of the same class, so a new character sees ranks and prices before its first visit (marked as seen by your other character).

## 1.17.0 - 2026-11-18
- **Profession tools** (fishing poles, Skinning Knife, Mining Pick, Blacksmith Hammer) no longer get a red arrow or a sell coin in your bags: the tooltip says "Keep - Fishing tool" instead of calling them a downgrade.
- **Bug reports explain themselves** - writing is now optional. The report adds the items you hovered lately (with the exact tooltip text and Mentor's verdict), where you are, what every feature shows right now (bag arrows, procs, trainer prices, upgrades, Level pace, professions, reminders), problems Mentor handled quietly, and a log of what Mentor did lately - also from before your last /reload.
- **Support Mentor** now shows the Buy Me a Coffee page (buymeacoffee.com/AGundersen).
- The CurseForge description and README describe the new Upgrades, Spells and Level pace features.

## 1.16.0 - 2026-11-17
- **New: XP from finished quests in Level pace** - a "Quests done" line shows how much XP the finished quests in your quest log give when you hand them in, and turns green with "= level!" when that is enough to reach the next level.
- **New: ranks and prices in the Spells tab** - open your class trainer once and Mentor remembers its whole list (also the ranks you can't learn yet) with the price that trainer asks you, so your reputation discount is included. The Spells tab then shows new ranks of spells you already know, with the rank after the name and the price on the right, and puts the price on new spells too. Spells your spec uses (from its guide, the class' everyday spells, or already on your action bars) say "Train now!"; the rest say "Optional" and come after them. The line at the top says what the recommended training costs, and what everything costs. The list updates every time you visit a trainer. `/mentor trainer` shows what Mentor read.
- **New: Upgrades** - the "Find more" button next to "Upgrades in your bags" in the Mentor window (or `/mentor upgrades`) opens "Where to get upgrades": the dungeons for your level that drop gear better than yours for the spec you play, best dungeon first, with up to three items each (one per slot), how much better they are, and the boss that drops them on hover (shift-click links the item). Rewards from the dungeon's own quests are included with a gold "Quest" tag (only quests for your faction that you haven't done, and only the best choice when a quest lets you pick one). Yellow with the level when you can't wear it yet. Under the dungeons, "From vendors" lists up to four uncommon or better items you can simply buy with gold, with who sells them and where (zone and map coordinates) on hover - only vendors friendly to your faction, a vendor in your zone first (vendor data from Questie's classic database). Gear from the new Forever quartermasters (Darkspear Raiders and its Alliance counterpart, Ratchet, Booty Bay, Gadgetzan, Everlook, Riverglades, Zephras Isle) is there too with a blue "Rep" tag, the price, and the reputation it needs compared with yours - shown when you are at most one standing away. It sits beside the Mentor window like the Settings and Extras panels. Loot and quests from Wowhead's WoW Forever zone pages: every dungeon from Ragefire Chasm to Stratholme and Scholomance (Scarlet Monastery split into its four wings, Blackrock Spire into Lower and Upper) except Shaper's Terrace and City of Dalaran, which Wowhead has no list for yet; quest rewards for every dungeon except Ragefire Chasm.
- The tabs in the Spells / Racials / Macros / Journey / Weapons / Words panel get widths that fit their names, so "Weapons" is no longer squeezed.
- **Rings and trinkets** are compared with both of the ones you wear: the tooltip shows a line per worn ring / trinket ("vs Ring A: +12% (swap this one)", "vs Ring B: -3%"). Mentor's verdict is against the weaker one, the one to swap. Trinkets whose only effect is on-use say "no stats Mentor can rate".

## 1.15.0 - 2026-11-17

- **New: where the profession trainers are.** When a profession is stuck at its skill cap, the Journey tab's "visit a trainer" row names a trainer for the next rank in your faction, with the place and map coordinates, and the panel next to the profession window lists up to three trainers for your next rank (capital cities first). Includes the special Artisan trainers, for example Drakk Stonehand (Aerie Peak) and Hahrana Ironhide (Camp Mojache) for Leatherworking and Brikk Keencraft (Booty Bay) for Blacksmithing. From Wowhead's WoW Forever profession guides and NPC pages.
- **Profession leveling: when you don't have the recipe**, the panel says where to get it - your trainer, the vendor that sells it for your faction with the place, or the special trainer / questline - and suggests a recipe you already know that still gives skill (orange first, then yellow) to craft meanwhile. The same suggestion shows when the guide's recipe has gone grey.
- **Profession leveling is now on by default.**
- Settings: a description that wraps onto a third line makes its row taller, so rows no longer overlap; some descriptions are shorter.
- The version in the Mentor window moved to the bottom right corner: in the top right it was hidden behind the Life log / Settings buttons.

## 1.14.0 - 2026-11-17

- **New: Profession help**, a Mentor panel next to the profession window, with two settings under Extra tools:
  - **Profession leveling**: **what to craft to level up** (from Wowhead's WoW Forever leveling guides) - the recipe coloured by its skill-up chance, about how many to craft and to which skill, and the next step. Tells you when you don't know the recipe yet or when it has gone grey.
  - **Craftable upgrades** (on by default): your known recipes that make an upgrade for the spec you play, best first (yellow with the level when you can't wear it yet). Hover for the item; click any recipe in the panel to show it in the profession window. The panel sits beside the window's side tabs, level with its top.
  - With Profession leveling on, the Journey tab shows each of your professions with what to craft - or for Mining, Herbalism and Skinning, what to gather and where.
- **Mentor's version** is shown in the Mentor window (top right), in Settings, and with `/mentor version`.

- **Fixed (#6): a proc icon could get stuck** on screen after its time ran out, with a flickering timer. The timer no longer restarts every update, procs whose time is up always go away, and a spell with no listed cost (for example in a form) no longer counts as Clearcasting.
- **Fixed (#5): the gold frame on loot rolls** now sits around the dice / coin picture itself, not the button's (sometimes larger) click area.

- **New: Proc alerts.** When something procs - Shadow Trance (Nightfall), Clearcasting, Maelstrom Weapon at 5 stacks, Fingers of Frost, Missile Barrage, Hot Streak, Surge of Light, Infusion of Light and more, or Overpower / Revenge / Riposte / Counterattack / Mongoose Bite becoming usable in combat - Mentor shows it two ways, each with its own switch under Talents & play (both on by default):
  - **Proc icon**: a big pulsing icon under your character with what the proc does, what to press, stacks and time left.
  - **Proc glow**: a gold, pulsing frame on the action bar button to press (Blizzard's bars).
  - Works in combat too, where the game hides buff names: WoW Forever hides your buffs from addons in combat, so Mentor also watches what the proc does: Shadow Bolt, Lightning Bolt, Pyroblast and similar spells becoming instant, and your spells becoming free (Clearcasting).
  - The icon sits under your character (above the action bars) with the game's own gold button glow around it; `/mentor procs move` lets you drag it anywhere (`/mentor procs reset` puts it back).
  - `/mentor procs test` shows an example; `/mentor procs debug` shows what Mentor can read (use it in combat).

- **Fixed: Mob warnings and Kill count were missing in 1.13.0.** A change to the rested XP tip removed the mob tooltip code by mistake. Both are back, and the kill count now also shows on mobs whose tooltip gives no readable unit (for example quest objectives).

- **Life log is easier to read:**
  - A new **Overview** at the top: gold now, time played, kills, deaths, quests and level-ups.
  - **Gold on all your characters** together ("Gold now" in the All chars column), and each character's gold in the Characters list. Other characters are counted from their last login with Mentor 1.13.0 or newer.
  - Sections fold: click a header to open or close it. Overview and Characters start open; Mentor remembers what you open.
  - Rows that are 0 everywhere are hidden.

- **New: Feral (Tank) for druids.** Druids now pick between "Feral DPS" and "Feral Tank" (a fourth spec button). Feral (Tank) follows the Mobalytics Bear Tank leveling order, rates gear for a bear (more Stamina, Armor and Dodge), and has its own How to play page and a Mouseover Growl macro.
- Talent orders checked against the latest guides (Nov 2026):
  - **Now from a guide** (before Mentor's own order): Protection Paladin and Discipline Priest (Mobalytics), Survival Hunter (LudiDeo's 1-60 guide on Mobalytics), Destruction Warlock (Warcraft Tavern - Mobalytics has none).
  - **Updated** because the guide changed: Affliction Warlock and Elemental Shaman.
  - The other 21 were still the same.

## 1.13.0 - 2026-11-12

- **New: Loot roll advice** (on by default, "Loot rolls" under Gear & loot): when a group loot roll appears, a "Mentor: Need" or "Mentor: Greed" tag sits above it with the reason ("upgrade +12%", "big upgrade" over +100%, "new slot", "only for Feral", "not an upgrade", "you can't use it"), and the recommended button gets a small gold frame just inside its edge with a soft pulsing light, like the quest pick (the pulse now works on every client). Need is only for the spec you play.
- Fixed (#4): Mana warning made the game block Mentor ("blocked from an action") when you were in a group, because it sent "Low mana!" / "Out of mana!" to party chat by itself - WoW Forever only lets addons send chat from a click. Now a "Tell group" button appears under the mana box for 10 seconds; one click tells your group.
- Fixed: after learning a weapon skill (for example Staves at a weapon master), items of that type still said "You cannot use this item" and had a red cross until you logged out. Mentor now checks again as soon as you learn a skill or spell.
- Auto vendor: the "only worth vendoring" list is now a Mentor window next to the vendor, with each item's icon, name in its quality colour and price. Untick the ones you want to keep (hover for the item tooltip), then "Sell" or "Keep all".
- **New: Gold graph** in the Life log ("Gold graph" button): your gold over time as a line, for the last 7 days, 30 days or everything, with the change over the period. Gold is recorded at most every 10 minutes from now on.
- **New: Words tab** (`/mentor words`): what aggro, pull, add, CC, wipe, OOM, LFG, rested, BoP/BoE and other words mean.
- **New: Kill count** in the mob tooltip ("Mentor: Killed: 23"), from the Life log, once you have killed one. "Kill count" under Help (on by default). Only kills that give experience are counted.
- **New: Mob warnings** in the mob tooltip: "Elite - bring a group" and "5 levels above you - very dangerous".
- **New: Help tips:** when you die, how to get back without the spirit healer's penalty; when you log out outside an inn or a city, that you get no rested XP there (in a small Mentor box right under the logout countdown, and in chat).
- Settings: new "Help" section (Help tips, Mob warnings, Kill count); Interface moved under Reminders.
- "Support Mentor" button in Settings (and `/mentor support`): shows the CurseForge page with the Donate button, ready to copy. The GitHub page and README link to it too.

## 1.12.0 - 2026-11-11

Where to go next, reminders, and a new look.

- **New: Journey tab** (`/mentor journey`): zones and dungeons for your level and faction - including WoW Forever's 9 new dungeons and new zones - and professions that suit your class.
- **New: Weapons tab** (`/mentor weapons`): the weapon types your class can learn, which you know, and which weapon master teaches the rest (10 silver).
- **New: Reminders** (on by default): new spells at your trainer when you level up, low ammo or reagents, almost broken gear, professions that need a trainer and empty bag slots - in a small box under the Mentor window, or on its own while the window is closed.
- **New: Dungeon tips:** a short tip about the dungeon and your role when you enter one.
- **New: a short tour** the first time you use Mentor (`/mentor tour` shows it again).
- **Settings are remembered for your whole account:** a new character starts with the settings you used last.
- **New look:** rounded Warcraft-style boxes and icon frames everywhere, a new Full build panel, and a new "Mentor pick" marker on quest rewards that says why it is the pick.
- Panels open on the left of the Mentor window when there is no room on the right.
- **Auto vendor** can also sell gear that Sell advice marks "Just vendor it" - it lists them and asks first, and never sells an upgrade for any of your specs.
- **Sell advice:** quest items and items with a "Use:" line say "Keep" unless the AH pays clearly more; profession tools are always kept; items worth twice the vendor price on the AH are recommended for the AH.
- The Report bug button only counts errors from the current Mentor version.

## 1.11.0 - 2026-11-10

Five tools in one addon, and a tidier settings menu.

- **New: Life log** (on by default; the window stays closed until you click the new "Life log" button or type `/mentor log`): your character's story - kills, deaths, gold, loot, crafting, professions, consumables, reputation, travel, groups and more - for the session, this character and all your characters. Coming from the LifeLog addon? Keep it installed for one login: Mentor copies all your data (LifeLog itself is never changed), then you can disable LifeLog.
- **New: Level pace** (off by default): XP per hour, time to level and kills to level in a small window (`/mentor pace on`).
- **New: Auto vendor** (off by default): sells grey items and repairs your gear at vendors, with check boxes for each and a small window with junk value and durability (`/mentor vendor on`; hold Shift to skip once).
- **New: One-key fishing** (off by default): one key casts Fishing and reels in the catch (`/mentor fishing on`, `/mentor fish`).
- **New: Mana warning** (off by default): a big LOW MANA / OUT OF MANA warning with a sound and an optional party message (`/mentor mana on`). Your ManaWarning settings are copied the first time.
- These come from the standalone LifeLog, LevelPace, AutoVendor, OneKeyFishing and ManaWarning addons. While one of those is still loaded, Mentor leaves the job to it.
- **Settings** open to the right of the Mentor window, in two columns with sections: Talents & play, Gear & loot, Interface, Gold, Extra tools and Mana warning.
- Bug reports include actions the game blocked.

## 1.10.0 - 2026-11-10

Sell advice, clearer tooltips and a better talent window.

- **New: Sell advice** (off by default, needs the Auctionator addon). Items you don't need say whether to sell them on the auction house, disenchant them or just vendor them, based on Auctionator's prices (the 5% AH cut included). Items worth selling get a gold coin or disenchant icon in your bags. Things you use (potions, food, campfire ...) and reagents for your professions say "Keep". Turn it on under Settings or with `/mentor sell on`.
- **Tooltips start with what to do:** "Equip", "Equip at level 24", "Keep - upgrade for <spec>" or the sell advice. The spec lines are shorter (just the arrow and the percentages).
- **New setting "Tooltip details":** turn it off to hide the stat explanations and the extra lines, so the tooltip only shows the verdicts (`/mentor details off`).
- **Talent window:** shows where your next 5 talent *points* go (not the next 5 talents), with talent icons, ranks and levels in a new strip above the window. The NEXT frame and the point numbers no longer cover the neighbouring talents.
- **New Mentor logo** on the minimap button and in the addon list.
- Bug reports include the sell advice and the prices it used for attached items, and the Report bug button says "No errors caught." when there are none.

## 1.9.0 - 2026-11-10

Better bug reporting.

- Errors inside Mentor are caught automatically (where they happened and how often). One chat hint per session points to `/mentor bug`.
- New "Report bug" window: pick the type of problem, describe it, and shift-click items into the text to attach them (tooltip text, stats and the verdict per spec are included).
- The finished report comes with a link to the bug report form on GitHub.
- The Report bug button shows how many errors have been caught.

## 1.8.0 - 2026-11-09

First release on CurseForge.
