# Starfall Kingdom

An original 2D pixel-art game that mixes top-down action-adventure with
side-scrolling exploration. It is built with the Godot engine, version 4.7.2,
and written in GDScript.

A medieval kingdom has been overrun by aliens, and their blue and pink
corruption is spreading over the land. You play Hydra, the last young squire
of Meadow Village. The project now holds a small playable
game: sixteen places and two houses to explore, many items to find, thirteen
kinds of enemies, a mini-boss and four bosses, from the village all the way to
the alien mothership.
Every kind of game file has a folder made for it, and automatic checks catch
the mistakes that usually break a Godot project.

The plan for the whole story, from the first screen to the ending, and what
to build next to get there, is in [docs/STORY.md](docs/STORY.md).

## Open the project

1. Download **Godot 4.7.2 (stable)** from the official release page:
   <https://github.com/godotengine/godot/releases/tag/4.7.2-stable>.
   Take the standard version for your system, not the ".NET" one.
2. Start Godot. In the Project Manager click **Import**, choose the file
   `project.godot` in this folder, and confirm with **Import**.
3. Press F5 (Cmd+B on a Mac) to run the game. The title screen appears;
   press Enter on NEW GAME, then on an empty save slot, to start. A short
   story is told first, in four
   pictures: Enter (or the sword button) shows a page's text at once, then
   turns the page, and Escape skips the rest.

Why exactly 4.7.2? The version is written in the file `.godot-version`, and
the automatic checks on GitHub test the project with exactly that version. A
different Godot version can rewrite project files when it opens them, and then
the project no longer matches what was tested. If Godot ever shows
"Warning: This project was last edited in Godot 4.7. Opening will change it to
Godot ...", click Cancel and install 4.7.2 instead.

The first time you open the project, Godot creates a hidden `.godot` folder
(its private cache) and small helper files ending in `.import` and `.uid`.
The helper files belong to the project and get committed. The `.godot` folder
never does. [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md) explains why.

## How to play

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Move | WASD or the arrow keys | D-pad or left stick |
| Jump (side-view rooms; in top-down rooms it dashes) | Space or Z | A |
| Dash (a quick dodge that uses stamina; nothing can hurt you while dashing) | Shift or L | Right shoulder (R1/RB) |
| Swing the sword (three quick swings are a combo; the third is a heavy finisher) | Left click, J or X | X |
| Dash strike: the sword button during a dash, or right after it | Shift, then Left click | R1/RB, then X |
| Sprint: keep holding the direction when a dash ends | Shift while moving, keep holding | R1/RB while moving, keep holding |
| Plunge (side-view rooms): down and the sword button in the air | S or Down + Left click | Down + X |
| Farm (in the field of Hydra's farm): till, plant, water or pick the patch in front of you | Left click, J or X | X |
| Spin attack (uses stamina): after a swing keep holding the sword button; let go once the hero flashes | hold Left click, J or X | hold X |
| Shoot an arrow | Right click, K or C | B |
| Set down a bomb (once you have some) | E or I | Y |
| HERO screen: your level and stats, items, upgrades, quests, fish and more (see below) | Tab | Back / Select |
| Pause menu | Esc or P | Start |
| Controls menu (on the title screen and in the pause menu) | C | |
| Full screen on or off | F11 or Alt+Enter | |

With the mouse, point and click: the sword swings towards the crosshair (in
the nearest of the four directions; left or right in side-view rooms) and a
right click shoots an arrow exactly at the crosshair, at any angle and
anywhere on the screen, in top-down and side-view rooms alike. The hero turns
the nearest way. With keys and the gamepad the sword swings the
way the hero faces, and arrows fly the way the hero walks, diagonals too: hold up
and right together and the arrow flies up and to the right. Let go of the two
keys and the hero keeps aiming that way, even if one key comes up a moment
before the other. In side-view rooms arrows fly left or right, or
diagonally up (or down) while up (or down) is held.

**Batting orbs back:** swing the sword (or spin) just as a glowing alien orb
reaches you and it flies back the way it came, faster and golden, with a
ting. A batted orb never hurts you, and the first creature it hits takes as
much as two blows of a plain sword. Sentries, ghost mages, burrowers and
the bosses that fire orbs can all be paid back this way; only the Great
Hopper's shockwaves along the ground cannot be batted. Guard Oswin in the
village knows the trick.

**Combos:** swing again right after a swing and the combo goes on. The
second swing sweeps the other way, and the third is a **finisher**: a wider,
heavier swing that hits twice as hard, reaches further and throws creatures
back. A creature thrown into a wall loses one more heart (SLAM!). Press the
sword button during a dash, or right after it, for a **dash strike**: a
lunging blow as heavy as a finisher.

**Dash and sprint:** every dash starts with a burst of wind. Keep holding
the direction when the dash ends and the hero **sprints** on, almost half as
fast again as walking, legs flying, with a faint blue trail. Let go, swing,
shoot or get hurt and the sprint ends.

**Plunge:** in a side-view room, hold down and press the sword button in the
air. Hydra turns the sword down and drops like a stone. A creature under the
blade is hit twice as hard and Hydra bounces off it, high enough to plunge
again; landing on the ground shakes it, hitting creatures standing close.

**Perfect dodge:** dash straight through a creature or a shot that would
have hurt you. The world slows for a moment, the dash costs no stamina and
your next blow is a **counter** that hits twice as hard.

**The streak:** every blow that lands without you being hurt in between
counts, and the number shows under the item slots with a bar for the time
left to land the next one (three seconds). Each hit of a streak gives a
little stamina back and rings a little higher. From 8 hits on the sword
burns: **FURY**, one more damage with every blow until the streak ends. A
long streak gets a word of praise when it ends. When the last creature of a
fight falls in a streak, it falls in slow motion. Arrows count too: every
creature an arrow hits adds to the streak, so you can mix sword and bow. From
5 hits on, every arrow is a **power shot**: it glows gold, trails light,
hits one harder and flies on through every creature in its way.

**Creatures fight back, and you can see it coming:** a creature gets a small
health bar over its head once it is hurt; the pale part shows what your last
blows took before it drains away. Before a creature attacks it **winds up**:
it crouches, shakes and glows red for a moment. Crystal walkers then ram you,
bats swoop, crystal guards bash, hatchlings pounce and sentries fire. Hit a
walker while it winds up and the attack is broken off.

**Loot:** coins and hearts hop out of a beaten creature or a broken pot and
fly to you when you come near, faster and faster. Coins picked up one after
another ring higher and higher, and the coin counter jumps.

**Light and shadow:** in the top-down areas everything that stands on the
ground casts a shadow away from the light: you, the creatures, the
villagers, trees, houses, pots, even a coin in the air. Outdoors the light is
the sun: shadows are long in the morning, short at noon and long again
towards the evening, the moon casts faint ones, and the shadows of clouds
drift over the land by day. A tree or a house you walk behind turns
see-through so you never lose sight of yourself, and a creature thrown by
the finisher flies in an arc over its own shadow.

**Smooth movement:** the game works out where everything is 60 times a
second, but draws it smoothly in between (physics interpolation, switched on
in `project.godot` under Physics > Common), so walking and scrolling look
even on any monitor, also one that shows 120 or 144 pictures a second. A
plain sword hit never stops the game; only a heavy blow (a finisher, a
counter, the blow that beats a creature) freezes it for a split second.

**Blood and gore:** every hit makes blood spurt out of a creature, the way
the blow pushes it, and the hero bleeds when hurt. A beaten creature bursts
in a mist and a spray of blood with a wet splat, is torn into pieces of
itself and bits of flesh, and leaves a pool of blood that spreads out. A
beaten boss takes a moment longer: it shakes, flashes white and bleeds from
everywhere before it bursts. The
blood that lands stays on the floor (and runs down the walls in side-view
rooms) until you leave the room. The kingdom's creatures bleed red, the
aliens green, the ghostly ones glowing ectoplasm; the alien gun turret is a
machine and only goes up in a puff. Switch BLOOD off under OPTIONS for
none of it.

**Weather:** now and then a shower of rain passes over the kingdom. In
the outdoor areas the sky darkens, rain slants down, drops splash on the
ground and you hear it pour; in a heavy shower lightning flashes and
thunder rolls a moment later. Caves, houses and the alien places stay dry. The rain keeps falling while
the world waits (talking, fishing, the pause menu), and fish bite best in
it.
A shower lasts a minute or two and then moves on; the weather is not
saved, so every adventure starts under a dry sky.

**Day and night:** the sun goes round as you play. An adventure starts at
eight in the morning and a whole day lasts 24 minutes of play (an hour is a
minute); the clock stops in the pause menu and is saved with the game. At
dusk the outdoor areas glow warm, then turn blue and dim; at night only the
ground round you is lit (much further, and warm, with the lantern), lamps
shine by the house doors and woken waystones glow. Fireflies come out,
crickets chirp (a shower hushes them), an owl hoots now and then, a soft
night tune slowly takes over from the area's music (it comes back at dawn), the
birds roost, alien prowlers come out to hunt (see below), elites appear twice as often, and silver eels bite best in the
dark. Dawn makes it light again. Caves, houses and the alien places are not
touched. The map in the pause menu shows the part of the day, and a little
picture next to the counters at the top of the screen shows it too: a sun
by day, a low sun at dusk and dawn, a moon at night.

**Alien prowlers:** at night (never by day) long, dark aliens on four
legs hunt in the fields, the Whispering Woods and on the Sunny Shore. Away
from the light you only see their glowing eyes. A prowler circles you,
then crouches with a growl as its eyes turn red: step aside, because next
it pounces straight at you. After a pounce it stands still for a moment;
strike then. Three blows beat one, and they often leave coins.

**The fallen stars:** at night (never by day) Vesper the stargazer stands
in the middle of Meadow Village, watching the sky. Three star shards fell
to the ground: one in the north-west corner of the fields, one in the
Whispering Woods, east of the stream, and one on the Sunny Shore. They glow,
and can be picked up, only at night. Bring all three to Vesper for the
**Moon Pendant**: at night, in the outdoor areas, every blow of your sword
and your spin attack does one more damage. The QUESTS page follows along.

**A dog of your own:** a scruffy stray dog hides in the ferns of the
Whispering Woods, south-east of the waystone, whimpering. Pet it (the sword
button next to it) and it comes along: from then on it trots after you in
every top-down room (it waits outside side-view ones) and sits down when
you stop. Its nose is keen. When you come near something buried, it runs
there and digs it up: six things lie buried round the kingdom, one each in
the village, the fields, the woods, on the shore, in the Hollow and by the
Proving Ring (coins, and a potion), and the QUESTS page counts them. Near a
piece of heart or a cracked wall it sits and barks. It never gets lost: if
it falls far behind, it is back at your side at once.

**Hedda the smith:** Hedda keeps a forge on the east side of Meadow
Village, beside the bounty board; you hear her anvil ring as you come near.
Beaten aliens sometimes leave **alien scrap**, a twisted shard with a green
seam (an elite alien always leaves three). It flies to you like a coin, and
from then on a scrap counter shows next to the others under the hearts. For
5 scrap and 50 coins Hedda forges **iron mail**: a steel plate, drawn after
your hearts, takes a heart's worth of a blow for you, with a CLANG! instead
of blood. A plate knocked away mends by itself after 8 seconds without a
blow. For 15 scrap and 120 coins more she tempers it into **starmetal mail**,
with two plates. After that she buys your spare scrap: 30 coins for every 5
pieces, and if you own the Golden Edge, she offers to temper it too: for 20
scrap and 150 coins it becomes the **Starmetal Edge**, which hits three
times as hard as the plain sword, and its swing glows violet. The QUESTS
page follows along. Your scrap is saved with the
game, and every plate is back in place when you load it.

**Birds:** little sparrows, robins and bluebirds peck about in the
village, on the shore, in the woods, at the shrine and round the Proving
Ring. They hop and chirp, and flutter off with their flock when you (or a
creature) come near; a while later they land again somewhere else. They
fly off when it rains and stay away until it is dry, and sleep at night.

**Elite creatures:** now and then one ordinary creature in a room is an
elite: it glows gold with sparkles rising round it, and "ELITE!" pops up
over it as you come in. An elite has three times the health of its kind,
hurts a heart more and is harder to push back, but gives four times the XP
and leaves a ring of coins. Bosses and alien eggs are never elites. Elites
are twice as common outdoors at night.

**Damage numbers:** each blow shows how much it took: a small number rises
from the creature you hit and drifts to one side, and a red "-1" rises over
the hero for each heart lost. Switch DAMAGE NUMBERS off under OPTIONS for
none.

**Levels and stats:** every creature you beat gives experience (XP; "+10
XP" rises over it). Enough XP raises your level: a pillar of golden light
rises round the hero, "LEVEL UP!" pops up over them, every heart and the
stamina bar fill up, and you get one point to spend. Press **Tab** (or
pause and choose CHARACTER) for the HERO page of the HERO screen: the hero
turns slowly on a lit pedestal above a ribbon with your level, the gold bar
shows the XP still needed for the next level, and each stat has a row with
its icon, five gems for its rank, what it gives now and a green + while a
point can go there. The tip of a stat tells what it does and what one more
rank would give (for example NOW: 20%. NEXT RANK: 40%.). While you have a
point to spend, a gold gem pulses on the HERO tab. Press Enter (or click)
on a stat to spend a point on it: its new gem
lights up with sparks and the hero swings the sword. Without a point the
row just shakes. Each stat goes up to rank 5:

- **HEALTH**: one more heart for each rank.
- **STAMINA**: a longer stamina bar. A dash uses a quarter of the starting
  bar and a spin attack a bit more; the bar fills up again by itself a moment
  after you stop. With too little stamina the hero cannot dash or spin and
  the bar flashes red.
- **ATTACK**: each rank gives every blow (sword, spin or arrow) 20 in 100 more
  chance to be a critical hit, which does one more damage ("CRIT!").
- **DEFENSE**: each rank gives 10 in 100 more chance to block a blow and take
  no damage ("BLOCK!").

Under the hearts and counters, the HUD shows your level ("LV3", gold with a
+ while you have a point to spend), the green stamina bar and the gold XP bar.
Your level, XP, points and ranks are saved with the game.

Point the mouse at anything in the HUD (the hearts, the steel plates, the
coins, keys, potions, bombs and scrap, the sun or moon, the level, the bars,
an item slot or a Kingstone socket) and a **tip** shows what it is, how many
you have and what it does, the same tips as on the HERO screen.

The sword (and the spin attack) also cuts tall grass and bushes;
now and then a heart or a coin is hiding in them. Pots (and the glowing
alien canisters on the mothership) break at any hit, from the sword, an arrow
or a bomb, and often hold a heart or a coin; they are back when you return.
Walking into the corner of a wall slides the hero around it, and a
jump that clips the edge of a ceiling or just misses a ledge is nudged past
it.

**Menus:** the title screen offers CONTINUE (once there is a saved game),
NEW GAME, OPTIONS, CONTROLS and QUIT, each with a picture and a line under
the menu that tells what it does. CONTINUE and NEW GAME then show the save slots
(see Saving below); BACK, Esc or the pause button go back. The pause menu offers RESUME, CHARACTER, ITEMS, MAP, QUESTS,
CREATURES, FEATS, OPTIONS, CONTROLS and SAVE AND QUIT, each with a picture;
the line at the bottom tells what the chosen one does. CHARACTER, ITEMS,
CREATURES and FEATS open the HERO screen (see below) on that page. OPTIONS (on the title screen
and in the pause menu) holds the MUSIC and SOUNDS volumes, FULL SCREEN,
SCREEN SHAKE (switch it off if the shaking of bomb blasts and boss landings
bothers you), BLOOD (switch it off for no blood or gore), DAMAGE NUMBERS,
FLASHING (switch it off for no bright flashes or quick blinking: lightning
only glows softly, a beaten boss glows instead of flashing white, the hero
turns see-through instead of blinking after a hit, and a charged spin glows
steadily), SHADOWS (switch it off on a slow computer: no shadows on the
ground and no cloud shadows) and TEXT SPEED (how fast the words of a conversation or of the
opening story appear: SLOW, NORMAL, FAST or INSTANT). Every line has a
picture and the line at the bottom tells what it does; left, right or Enter
change a line. The map shows every
place you have been, the ways between them, a ? for a way you have not taken
yet, a blinking frame round the place you are in, and the time played. A
gold diamond marks the place where the main quest goes on, and a small dot
each place where another quest you know of goes on. Point at a place with
the mouse (or pick it with the arrow keys) and a box tells what is there: the
quests that go on there, whether its waystone is awake, and how many hidden
things you still have to find there.
**Waystones**, old standing stones with a carved rune, stand in the village,
the fields, on the shore, in the woods and in the Hollow: walk up to one to
wake it. The map then marks every waystone you have woken; pick one with the
arrow keys and press Enter (or click it) to travel there at once. There is no
travelling while a boss is fighting you, and no walking out either: while a
boss lives, a red alien seal shuts every way out of its room, and it breaks
when the boss falls.
QUESTS opens the QUESTS page of the HERO screen (see below). The moment you earn a feat (see the FEATS
page below), a banner with its medal slides down at the top of the screen.
Choose with the arrow keys, W/S, the gamepad or the mouse; Enter or a click
picks a line; left and right (or a click on the left or right half) change a
volume.

**The HERO screen (Tab):** everything about the hero on seven pages, each
behind a tab with a picture (the open tab also shows its name): **HERO** (level, experience, points and the
four stats, and along the bottom the hearts, the steel plates of your mail,
the stamina, the coins, the foes defeated and the time played), **ITEMS**
(a box with its picture for every item you can keep, with how many coins,
keys, potions, bombs and pieces of heart you carry), **UPGRADES** (a card for
each piece of gear, SWORD, BOW, ARMOR, BOMBS, FISHING and EXPLORING, showing
its steps left to right with arrows between them and how many you have
found), **QUESTS** (a row for every quest you have heard of, finished ones
last: a crown for the main quest, a note for a side quest, a skull for the
bounty up on the village's bounty board and a green tick once done; a dot
for each step, green once done and gold for the step you are on; and the
place on the map where it goes on. Its tip tells what to do next. When the
list is longer than the page, moving down past the last row, the mouse wheel
over the list or the little arrows at the right scroll it. Under the list,
the pieces of heart, the secrets and the quests done are counted), **FISH**
(a box for every kind of fish, the coins, what your catch
is worth, the fish log and the catch of the day), **CREATURES** (the
creature book: a box for every kind of enemy; a kind you have not beaten yet
is only a dark shape, and once you beat one its tip tells its name, how many
you have beaten and a tip about it) and **FEATS** (sixteen goals to earn over
an adventure, as medals: beat 100 creatures, beat an elite, reach level 12,
catch every kind of fish, find every secret, win in Hero Mode and more; an
earned feat has a gold medal, one not earned yet is dark with a little bar
for how far along you are, and a long bar shows how many you have earned).
It is made to be easy for
everyone: point at anything with the mouse, or move to it with the arrow
keys, WASD, the D-pad or the stick, and a gold frame goes round it and a
**tip** pops up next to it with its picture, its name and what it does.
A tip shows only while you point at something: a page opens with none, and
it goes away again when the mouse moves off the boxes.
Something not found yet is a dark shape with a ?, and its tip tells
**where to look for it**. Q and E, the shoulder buttons, the mouse wheel
(over a page with nothing to scroll), the keys 1 to 7 or a click on a tab
change the page; Enter or a click on a
stat spends a point. The bar along the bottom shows the keys as keycaps
(your own bag key included). Tab, Esc, the pause button or the X in the
top corner close the screen; nothing else does, so a stray click never
throws you out. The screen opens on the page you looked at last.

**Saving:** the game saves by itself each time you enter a room and whenever
you find something, so CONTINUE puts you back at the last room entrance with
everything you had, including the time played and the foes defeated. A night
at the inn on Market Row saves too.
There are three **save slots**, so up to three adventures can be kept side by
side. Each slot line shows the hero's level, the time played and the place,
and a star once that adventure has been won. CONTINUE lists the slots that
hold an adventure, with the one played last chosen; NEW GAME lists all three,
with the first empty one chosen. A slot that already holds an adventure must
be picked twice for a new game, because that adventure then starts over.
The slots are the files `save_game.cfg`, `save_game_2.cfg` and
`save_game_3.cfg` in Godot's `user://` folder (a save from before there were
slots shows up as slot 1); delete a file to forget that adventure. Each time the hero arrives in a room (and after CONTINUE)
they blink for a second and cannot be hurt, so a foe near the way in cannot
strike before you can move. A save from an older version of the game still
loads: anything it lacks starts from zero, and if the room's entrance was
renamed (or the save names none) the hero starts at the room's first entrance.

**Changing the buttons:** choose CONTROLS (or press C) on the title screen or
in the pause menu. Each row has a picture, the action's name, its three keys
or mouse buttons and a drawing of its gamepad button (gamepad buttons stay
as they are); the gold line under the rows tells what the chosen action does,
and the line under it which gamepad button does it.
Choose a box with the arrow keys or the mouse, press Enter (or click), then
press the new key or mouse button. Each action can have three. Delete clears a
box, R puts every button back as it was at the start, Esc goes back. Your
choices are saved on your computer (in Godot's `user://` folder, file
`controls.cfg`) and kept for the next game, and so are the volumes, full
screen, screen shake, blood, damage numbers, flashing and text speed (`settings.cfg`). The starting buttons are the Input Map in Project Settings.
Signs and item messages always name your own buttons: in a sign's message,
write `{jump}`, `{attack}`, `{shoot}`, `{dash}` or `{move}` and the game puts
in the buttons. A sign can change its words as the story goes on: select it
and fill in **Later If** (an item or a saved flag, like `ship_escaped`) and
**Later Message**.

**Talking:** walk up to a villager until a hint appears above their head,
then press the sword button (or left click). Press it again (or Enter, Space,
a click) to show the rest of a line and go on. The world waits while you
read. The speaker's portrait stands beside the words: their mouth moves as
they talk, and they blink now and then. Villagers say new things as the
adventure goes on, so talk to them again after finding something.

The sword and the bow have to be found first. A short walkthrough of what is
there so far:

1. **Meadow Village** (top-down). Six villagers live here; Elder Wren by
   the ruins knows where to start. Orla the seer stands west of the pond:
   for 10 coins her crystal ball tells you where the next secret or piece
   of heart you have not found yet is hidden (easiest first). The first
   talk is free, and a hint you paid for she repeats for free until you
   find that thing. The bounty board north of the east road, by Guard
   Oswin, posts one hunting job at a time (BEAT 10 CRYSTAL WALKERS; the last
   one asks for alien prowlers, so it is done at night); a gold
   "!" over it means a new bounty or a reward is waiting. Only creatures
   beaten after a bounty goes up count; the QUESTS page shows how far
   along it is, and a message tells you when it is done. Walk back to the
   board for the coins and XP. Beside it stands Hedda the smith's forge
   (see **Hedda the smith** above). The chest in the old
   stone ruins north of the start holds the sword. Walk into the door of the left house to enter
   the **Cozy Cottage**, Hydra's home: one chest holds a key, another holds
   coins. The big **storage chest** by the back wall keeps what you do not
   want to carry: stand by it and press the sword button to open it, then
   choose a row with up and down (potions, bombs, alien scrap and each kind
   of fish) and press right to store one, left to take one back, the sword
   button to store all of it or jump to take all of it back (never more
   than your bag holds). What lies in it is kept in your saved game. The
   cottage comes furnished, and you can make it your own: stand by the
   **planning desk** left of the door and press the sword button (DECORATE).
   The furniture you own but have not set up waits in the bar at the edge of
   the screen; choose a piece with Q and E (or the mouse wheel), move the
   frame with the arrows or the mouse, and press the sword button (or click)
   to set it down. A green frame fits, a red one says why not: floor pieces
   stand on free floor, paintings, clocks and banners hang on the back wall,
   rugs lie anywhere on the floor, and nothing may stand in the doorway or
   shut off a corner of the room. Press the sword button on a piece to pick
   it up and move it; the bomb button (or the right mouse button) puts it
   back in the bag. Esc is done, and the room is saved with your game.
   New furniture comes from **Hearth & Home** on Market Row (see below).
   Hedda's
   forge in the village sells the Golden Edge (50 coins: your sword hits
   twice as hard, and its swing turns gold) and a shield (40 coins: enemy
   shots that fly at your front glance off it, except while you swing the
   sword); Tobin's store on Market Row sells potions, bombs and a lantern
   (walk into one to buy it). In every shop, stand near a thing
   for sale or point at it with the mouse and a tip shows its picture, what
   it does and its price, and in red how many more coins you need when you
   are short. Stand by the bed in the corner and
   press the sword button to sleep: by day you wake after dark, at night you
   wake in the morning, and every heart is full again. Against the back
   wall stands your trophy cabinet: a trophy appears in it for each boss
   you beat (the Horned Brute's horn, the Burrower Queen's fang, the Great
   Hopper's crest, the Crypt Warden's broken blade and the Overmind's eye)
   and a golden cup for the Champion's Crest. A new trophy twinkles until
   you walk up to the cabinet, which names it with a chime. Behind the
   cottage a cobbled path leads north through a gate in the village wall to
   **Hydra's farm** (see **Farming** below). The key opens
   the locked right house, the **Old Storehouse**, where a heart container, a
   potion and five bombs wait. Walk into the old well by the road (Pip has
   heard something in it) to climb down its rope into **the Old Well** (side
   view, optional): a tall cistern with bats, a spider, an alien and a
   hopper.
   Springboards throw you high into the air, about five tiles; hold the jump
   button as you land on one and it throws you higher still. That is the
   only way up to the highest plank, where a chest holds the **big bomb
   bag**: you can carry 40 bombs instead of 20, and 10 come with it. Jump up
   into the shaft from the landing to climb back out. With the feather cloak
   (from the Gull Cliffs), walk off the west end of the landing and glide
   towards the west wall for a piece of heart. At the foot of the
   well, on the left, a cracked wall croaks: blow it open with a bomb and
   crawl through into the **Hopper Den**, where the **Great Hopper** lairs, a
   huge red hopper with a crest of spikes. It crouches, then leaps high at
   you; when it lands the room shakes and a shockwave runs along the floor
   both ways: jump over it. Strike while it sits panting after a landing.
   Once badly hurt its eyes turn red, it is quicker, and it calls small
   hoppers down from the dark. An alien seal shuts the doorway behind you
   until it falls. Beat it for a heart container, and the **Sea Kingstone**
   it swallowed long ago appears in the den. The road east leads out of the village, and a path south leads to
   the **Sunny Shore** (top-down): a meadow on a cliff, stairs down to a
   sandy beach and a shallow sea you can wade in, the place where something
   alien crashed (a crystal guard keeps watch over the wreck), two chests (coins and a potion) and Old Nell, who saw it
   land. A cracked part of the cliff, east of the stairs, can be blown open
   with a bomb: behind it is the **Sea Grotto** (side view), a secret cave
   with a chest of coins on a high ledge and a heart container sealed behind
   cracked rock (one more bomb). Old Nell's lucky shell lies in there too,
   on a plank on the way up: bring it back to her for a potion. A piece of
   heart floats high in the air: only a glide with the feather cloak from
   the ledge with the coin chest reaches it.
   Maren the angler, Old Nell's granddaughter, fishes on the beach too and
   gives you her spare **fishing rod**. With it you can fish in **any
   water**: stand at the edge of a pond, a river, the sea or a glowing alien
   pool (or wade in), face the water, and when "FISH" shows over your head
   press the sword button to cast (with the mouse, click the water). Her
   fishing post on the beach works too. The world waits while you fish:
   1. **Wait** until the float is pulled right under. Now and then a fish
      only nibbles and the float twitches: pressing then (or any time too
      soon) scares the fish.
   2. **Hook** it: press the sword button the moment the float goes under.
      Fast fish give you less time. Hooked at once is a **PERFECT HOOK**:
      the catch bar starts fuller.
   3. **Reel it in**: a fish swims to and fro along a bar. Hold the sword
      button and the green part moves right; let go and it slides back.
      Keep the fish in the green and the catch bar on the right fills; let
      it out and the bar drains. Full: the fish is yours. Empty: it is gone.
   4. **Runs**: a strong fish suddenly makes a dash for it (IT'S RUNNING!).
      Mash the sword button fast enough before the time runs out to hold
      it, and the catch bar jumps up; too slow and it pulls line (the bar
      drops a lot). Rare fish need more presses.
   Not while a creature is close by: then the sword button swings the
   sword. Every kind
   of water has its own fish: ponds and rivers (perch, brook trout, the mud
   catfish that feeds at night), the sea (flounder, red crabs, glowing
   guppies) and the alien pools in the lair and the hatchery (goo leeches
   and the rare star squid). A fish you land goes into your **bag**: press
   **Tab** and pick the FISH page to see it, with a box for every kind of
   fish; its tip tells what it is worth and where it bites (a kind never
   caught shows only where it bites). Below are the coins your whole catch
   would fetch and the fish log. Bring the catch to
   Maren: talking to her sells it all. Old boots are tossed back. Every day
   one kind of fish is the **catch of the day** and sells for three times
   its worth: whoever buys fish names it, and its box on the FISH page
   says 3X.
   Catch a minnow, a perch, a silver eel and an alien guppy, and the
   **golden carp** may bite: it pulls hard and is worth 100 coins. Fish
   bite best in the rain: silver eels and glowing guppies come more often,
   old boots less, and the golden carp more often too. Silver eels feed at
   night: they bite more than twice as often after dark. Esc puts the rod
   away.
   West of the village square runs **Market Row**, a cobbled street lined
   with the village's shops: the inn, the tavern, the **Lucky Star casino**,
   the general store and **Hearth & Home**, the furniture shop. A small
   square with a well and a
   pond lies across the street. At the end of the street the road goes on to
   **Meadow Harbor** (top-down), with the docks and the sea. **Tobin's
   Goods**, the general store, sells potions and bombs, and Tobin buys any
   fish you catch (talk to him to sell your bag: while you carry fish, the hint
over his head says SELL FISH). Your purse holds up to 99,999 coins. **The Salty Gull** is the
   tavern: a bowl of Greta's fish stew fills every heart for 10 coins (walk
   into the bowl by the bar), and Lyra the bard sings of glowing fish in the
   deep. Marlow deals **High or Low** at a card table there: 5 coins a game.
   A card from 1 to 9 is turned over; say whether the next is higher or
   lower (left or right). Each right guess makes the pot bigger (8, 12, 20,
   30, 50, up to 80 coins); take it with the sword button whenever you like,
   but a wrong guess, or the same card again, loses it.
   **The Lucky Star** is Viola's casino on Market Row. Walk up to a **slot
   machine** and press the sword button: a pull costs 5 coins and the three
   reels spin; press again to stop them one at a time, or let them stop by
   themselves. Three of a kind on the middle line pay the pay table on the
   left (cherries 5 times the bet, bells 10, coins 15, clovers 30, stars 60
   and three crystals, the jackpot, 150 times); two cherries pay twice the
   bet. The three gold machines bet 25 coins a pull and pay five times as
   much. Silas deals **blackjack** at the green table for 10 coins a hand:
   get closer to 21 than the dealer without going over. Left takes a card
   (hit), right stands, up doubles the bet for one last card. The dealer
   draws until 17. A win pays twice the bet, a blackjack (an ace and a ten
   or a picture card) two and a half times, and a tie gives the bet back.
   The purple table plays High or Low for 25 coins a game, with pots five
   times as big. At **Hearth & Home**, Juniper the carpenter sells
   handmade furniture: talk to Juniper once to hear about the shop, then
   again to open the catalogue. Its three pages (FLOOR, RUGS and WALL)
   hold 56 pieces, from a 10-coin stool to the fish tank and the grandfather
   clock; choose one with the arrows or the mouse, turn the page with Q and
   E, and press the sword button (or click) to buy it. What you buy goes
   into your furniture bag, ready at the planning desk in the cottage.
   At **the Rose and Anchor**, Fenwick's inn, a night costs 10 coins:
   stand by a bed and press the sword button, and you wake with every heart
   full and your journey saved. Three wooden docks run out over the shallows
   to **deep water**, too deep to wade; from a dock you can cast into it
   (the fishing box says DEEP SEA). Out there bite fish found nowhere else:
   sea bass, lanternfish (they feed at night) and the giant tuna (it loves
   the rain); the fish of the sea come too, but less often. Catch all three
   and the legendary **starfin** may rise: it fights like a storm and is
   worth 150 coins. Captain Corwin, the harbor master, keeps the middle dock.
   Land **eight kinds** of fish (any water counts) and he gives you his
   **sturdy line**: the catch bar drains more slowly while a fish is out of
   the green.
   Tobin sells a **shiny lure** for 40 coins: fish bite sooner, and the
   rare ones twice as often. Both show on the ITEMS and UPGRADES pages of
   the HERO screen (Tab),
   and the QUESTS page follows Corwin's line and the hunt for the starfin.
   On the map the harbor counts as part of the village.
   A **rowing boat** waits at the end of the harbor's first dock: stand by
   it and press the sword button (ROW) to row out to **Lighthouse Isle**
   (top-down), and its own boat rows you back. Round the isle the shallows
   are a **reef** (the fishing box says REEF FISHING), where coral snappers,
   pufferfish (they like the rain) and parrotfish bite; past the reef the
   water is deep-sea water. **Keeper Tamsin** lives by the lighthouse: its
   great lamp went cold when aliens nested in the tower. Inside, the tower
   is a dark climb (side view) of planks, crumbling boards, bats, a hopper
   and a skimmer; walk up to the lamp at the top with the lantern to light
   it, and the dark lifts. From then on the lighthouse shines, and at night
   its beams sweep the sea. Tamsin gives you her **golden hook**: the catch
   bar fills faster, so fish come in sooner. Then she tells of the
   **moonray**: once you have caught the three reef fish it may bite at
   night (never by day), and it is worth 120 coins. The QUESTS page follows
   both. On the map the isle counts as part of the village too.
   A gap in the shore's west cliff leads to **the Gull Cliffs** (side view,
   optional): sea cliffs in the open air, with a waist-deep sea, a hopper,
   a wisp and alien skimmers: flat fliers that sweep to and fro and, when
   you are below one, stop with a red eye and dive at you, then climb back
   up (strike then). Ledges climb from the shore to a high outcrop where a
   chest holds the **feather cloak**: in side-view rooms, hold the jump
   button while falling and the cloak spreads, so you sink slowly and can
   glide far. Warm wind rises from an alien vent on a rock in the sea;
   glide into it and it carries you up. Ride it to the top, then glide over
   to the tall west cliff, where a heart container waits. From the top of the
   wind, a glide east over the sea reaches a piece of heart floating in the
   sky.
   A path north, past the ruins, leads to the **Whispering Woods** (top-down,
   optional): a forest with a stream, Rowan the hunter's camp and a grove
   the aliens spoiled, where a chest holds five bombs. Alien burrowers tunnel
   under the ground there: a heap of dirt creeps towards you, then a worm
   bursts out and spits. Nothing can hit it underground; strike it while it
   is up, and a hit sends it back down. Beat every creature in the woods in
   one visit and Rowan gives you steel arrowheads: your arrows hit twice as
   hard. Eight straw targets stand round his camp: once you have the bow,
   your first arrow in one starts a 40-second clock (shown at the top of the
   screen). Hit all eight in time and Rowan's quiver is yours: the bow then
   shoots three arrows at once, fanning out. If time runs out the targets
   stand up again for another try. The trail goes on north to **the Hollow** (top-down, optional), where
   the **Burrower Queen** nests: a mini-boss that tunnels like her brood but
   stays up longer, spits fans of globs and, every other time she comes up,
   calls small burrowers out of the ground. Hits do not send her down (only
   a flurry of them). She leaves a heart container behind, and her alien
   seal on the tunnel east of the Hollow breaks: it leads to **the Old
   Mine** (side view, optional), where lifts ride over lava and up a shaft
   and rotten planks break under you if you stand still. Two pieces of heart
   wait there, with a chest of bombs and a chest of coins, and the lucky
   pickaxe that Doran the miner (in the village, by the well) left behind:
   bring it back to him for his lucky charm, and beaten foes, cut plants and
   broken pots leave hearts twice as often. Beside the pickaxe, at the mine's
   far end past the second lava pit, lies the **Earth Kingstone**. Doran also hid his savings in a
   nook high over the first lava pit, where heat rises like a chimney: once
   you have the feather cloak (from the Gull Cliffs), glide in the heat to
   ride it up.
2. **Corrupted Fields** (top-down). Aliens, floating wisps, a ghost mage
   that shoots orbs, and alien drones: small flying saucers that circle you,
   stop and turn red, then dive straight through where you stood (step
   aside, then strike while they slow down). Glowing orange lava hurts; blue water is safe to wade
   through. A heart container sits inside a ring of lava. Two pink crystals
   block the road east; a sword cannot break them. The cave in the north wall
   is the way forward. Farmer Bram's goat Bessie is hiding somewhere here:
   find her and he pays you 50 coins. A path in the south wall leads to the
   **Forgotten Shrine** (top-down, optional): push the three sandstone
   blocks into the three sockets in the floor (walk into a block to push it
   one tile) and the old seal in front of the sanctum breaks; the chest
   behind it holds a heart container. A block stuck in a corner goes back to
   where it started when you leave the shrine and come back. Stairs in the
   corner of the sanctum lead down to the **Sunken Crypt** (top-down,
   optional), which is pitch dark: you see only a little way round you, and
   glowing wisps drift out of the dark. Tobin's store sells a **lantern** for
   30 coins: with it you see much further, and walking up to one of the four
   cold braziers in the crypt's corners lights it for good. In the middle of
   the crypt a knight kneels asleep, wrapped in purple alien growths, and
   each brazier you light makes it stir. Once all four burn, the dark fades
   away, the whole crypt is lit (for good) and the knight rises: the **Crypt
   Warden**, a boss. It swings its sword when you come close (a red glint on
   the raised blade warns you first) and charges when you keep away; a
   charge into a wall or a pillar leaves it stunned on one knee. Below half
   health the parasite on its arm spits out hatchlings. When it falls, the
   parasite dies and **Captain Aldric**, the leader of the lost knights,
   wakes up where it fell: he gives you the **Sun Kingstone** and goes home
   to the village. The crypt seal breaks too, and the chest behind it holds
   a heart container. East of the shrine's garden lies **the Proving Ring**
   (top-down, optional), an old arena of the kingdom's knights. Strike the
   gong in the middle (sword, arrow or bomb) and the doorway shuts: three
   waves of foes come one after another, and each wave appears once the one
   before it is beaten. Beat the last foe and the trial is won for good: the
   doorway opens, and so does the gate in front of the prize in the north
   wall, a piece of heart. Falling or leaving before the end starts the
   trial over.
3. **Crystal Cave** (side view). Jump down the planks and ledges (you can
   jump up through wooden planks), avoid the bats, the spiders that drop on
   their threads when you walk under them (one hangs right over the chest),
   the alien hopper (a squat purple alien that crouches low, then leaps at
   you: strike it while it sits after landing; hoppers live in every cave
   and one hops about the Sunny Shore), the grey metal spikes on
   the brick shelf and the lava pit in the floor (the pool of water is safe).
   The chest at the bottom right, under the brick shelf, holds the
   bow (drop through the gap at the shelf's right end). Climb back up the
   planks and leave through the doorway at the top left. Later, with the
   feather cloak, come back: an alien vent on the brick shelf blows wind
   up to the roof, and from its top a glide to the left reaches a piece of
   heart.
4. Back in the fields, shoot both crystals with arrows, then go east.
5. **Alien Lair** (top-down). The Horned Brute walks at you, stamps, then
   charges. When it crashes into a wall it is dizzy for a moment: strike
   then. Beat it, and a portal tears open in the middle of the lair (but it
   burns red with alien light and throws you back: see below), and
   the alien door on the lair's east side shuts down. Behind it is the
   **Alien Hatchery** (top-down, optional): crystal eggs line the floor.
   They never move and touching one does not hurt, but while you are near,
   an egg swells, cracks and lets out a small crystal hatchling that scuttles at you
   in quick bursts. A few hits smash an egg; one hit beats a hatchling.
   Smash every egg and beat every hatchling, and the door to the back
   chamber opens on a chest with the **wind boots**: you run faster and
   your dash is ready again sooner.

   Back in the village, Elder Wren tells the old story of the three
   **Kingstones** (Earth, Sea and Sun): carried together they shield your
   mind, so the portal cannot take you over. The QUESTS page and the map
   then point to each one, in any order: the far end of the Old Mine, the
   Great Hopper's den under the village well, and the Sunken Crypt, where
   the Crypt Warden guards the Sun stone. Three sockets under the sword and bow in the HUD fill as you find
   them. With all three, the portal's light turns gold and lets you through.
6. **Alien Mothership** (top-down), through the portal once you carry the
   three Kingstones. An energy gate
   blocks the way north to the core. Two power crystals feed it: one in a
   closet behind cracked bricks in the south-west (a bomb; the chest near the
   portal holds five), the other on an island in a lava lake in the
   north-east (arrows, from the walkway). Cracked bricks in the north-west
   hide a heart container. Five of the king's lost knights hang asleep in
   glass alien pods around the ship (one behind those cracked bricks, one
   past the gate). Three hits break a pod: the knight hands you a gift (a
   potion, bombs, coins, or a heart container from old Sir Osric) and goes
   to guard the portal, where you can talk to them. Alien sentries guard the hall: they never move,
   and their lens glows red just before they fire a burst of orbs. Three
   hits break one; a wall keeps you out of their sight. Two crystal guards
   (violet crystal walkers with a crystal blade) stand in front of the gate. Their energy shield stops sword hits and
   arrows from the front, and they keep turning to face you, but slowly:
   dash around one and strike it from the side or from behind, or use a
   bomb (a blast goes round the shield). Close up, a guard bashes forward
   with its shield. The portal at the bottom leads back to the lair.
7. **The Core** (top-down). The Overmind, the mind behind the invasion, sits
   in a glass dome behind a shield, firing rings and volleys of orbs. A
   moment after you walk in, your three Kingstones rise over your head, fly
   into the shield one by one and shatter it for good. From then on its eye
   stays shut while its wisps live (purple threads tie them to it): cut them
   down and the eye opens, marked by yellow corners. Strike it then, with
   the sword, arrows or a bomb, before it shuts again behind new wisps.
   Below half health it attacks faster and calls more wisps. Destroy it and
   the mothership starts to fall: a clock at the top gives you 40 seconds to
   run back to the portal in the great hall. The ship shakes, pieces of the
   ceiling crash down (a red ring marks where), the aliens have fled, and
   heaps of wreckage block the straight way, so run east, back west and
   down. Too slow, and you try again from the core. Through the portal, the
   ending is told in five pictures (the ship falls into the sea, the
   knights come home, a feast, Elder Wren knights the hero, and far away a
   second green star). Then comes
   the victory screen. It says how much of the adventure you completed
   (every quest, secret and piece of heart counts the same) and shows
   eight boxes with a picture each: your hearts, coins and level, the time
   played, the quests you finished, the secrets you found (the four
   cracked walls that hide places, the shrine's seal, the big bomb bag in
   the Old Well and Doran's savings in the Old Mine), the pieces of heart
   and the foes you defeated.

**After the end:** CONTINUE on the title screen takes you home to Meadow
Village to finish what is left (quests, secrets, pieces of heart). The five
knights are home, standing on the village road; Elder Wren, Mira, Pip and
Orla talk about the victory (and that second green star), the sign by the
start welcomes you home, and the portal in the lair has closed for good.
The purple has faded: the Corrupted Fields are the Green Fields now, and
the spoiled grove in the woods and the Hollow are green again. Dame Brenna
tells of a new **silver gong** in the Proving Ring: strike it
for **the Champion's Trial**, the Horned Brute, the Burrower Queen and the
Crypt Warden again, one after another, with no rest between them. Win it for
the **Champion's Crest**: while no foe hurts you, a heart mends every few
seconds. The trial's bosses give plenty of XP, and you can fight them as
often as you like until you win.
On the Sunny Shore, the crash of the falling ship has shaken loose the
**rockfall** in the east cliff (Pip tells you about it): the way east leads
to **the Fallen Ship**, a broken piece of the mothership lying on the beach
among burning heaps of hull. The last aliens guard it: walkers and a drone
on the sand, guards, sentries and wisps in its three chambers. A chest in
the last chamber holds the **scout eye**: with it, the map marks every
place where a piece of heart or a secret is still hidden with a pink
sparkle, and counts them (HIDDEN at the bottom). The secret room in the
mothership is gone with the ship, so the map and Orla leave it out.

**Hero Mode:** once an adventure has been won (its save slot shows a star),
NEW GAME asks NORMAL or HERO MODE after you pick a slot. In Hero Mode every
foe has half as much health again (and gives half as much XP again), every
blow costs you twice the hearts, and foes, plants and pots leave hearts half
as often. The slot's line on the title screen says (HERO), and so does the
HERO page of the HERO screen.

**Pieces of heart:** sixteen are hidden around the kingdom (the villagers drop
hints, thickets can be cut open, cracked stone can hide one, and four float
where only a glide with the feather cloak gets you; Orla the seer sells hints
too). Each one fills a quarter of an empty
heart after your last heart in the HUD; every fourth gives you one more heart
for good.

The numbers under the hearts count your coins, keys, potions and bombs. A
bomb blinks for a moment after you set it down, then blows up: it hurts
enemies and breaks cracked walls, and it costs you a heart if you are still
standing next to it. Enemies
sometimes drop a coin. Down to your last heart, it blinks in the HUD and a
soft double beep warns you every few seconds. A potion is drunk by itself the moment you lose your
last heart and fills every heart again. Without a potion, losing every heart
shows GAME OVER, and you start again at the entrance of the room with full
hearts. Items, coins, opened chests and doors, and broken crystals stay.

Every area has its own music, and everything the hero does makes a sound.
The music and sound volumes are saved on your computer (`settings.cfg`).

### Farming

North of the cottage, through the gate in the village wall, lies **Hydra's
farm**: a big fenced field of grass, a seed stand, a shipping bin, a well and
a small pond (fish bite there too). It is the calm side of the game: grow
crops, sell them and grow more.

1. **Buy seeds** at the seed stand by the gate: walk into a packet to buy
   five seeds (turnip 10 coins, carrot 20, pumpkin 40, starmelon 60). The
   seeds you bought last are the ones you plant first.
2. **Work the field.** Stand next to a patch of the field and face it: a
   frame shows the patch and a word over it says what the sword button does
   there. On grass it **tills** the soil; on bare soil it **plants** a seed;
   on a crop that is dry it **waters** it (the soil turns dark); on a crop
   that is ready it **picks** it. With the mouse, click the patch next to
   you. Tilled soil next to tilled soil makes one big field.
3. **Let it grow.** Every midnight each watered crop grows a day and the
   soil dries out again, so water your crops every day. A dry crop waits.
   Sleeping in the cottage bed brings the morning sooner, and rain waters
   the whole field for you. A turnip is ready in 2 days, a carrot in 3, a
   starmelon in 4 and a pumpkin in 5. Ready crops twinkle. A picked
   starmelon (an alien melon) grows back and is ready again 2 days later;
   the others leave bare soil to plant again.
4. **Ship your crops.** Walk up to the shipping bin by the gate: every crop
   you carry is paid for at once (turnip 4 coins, carrot 7, starmelon 10,
   pumpkin 16). Its tip says how many crops you have shipped in all.
5. **Grow the farm.** The stand also sells **sprinklers**, one at a time
   (100, 140, 180 and 220 coins). Each stands in the field and waters the
   24 patches round it every morning, so you only need to plant and pick
   there.

While you are on the farm, the top right of the screen shows the seeds you
will plant next and how many crops you carry. The field, your seeds, your
crops and the sprinklers are kept in your saved game.

### Where things are in the project

| To change | Look in |
|---|---|
| The hero (speed, jump height, sword, spin attack, bow) | `src/entities/player/player.tscn`: select the Player node, the values are in the Inspector |
| Combos, the finisher, the dash strike, the perfect dodge, the streak and FURY (how many swings, how hard, how far a creature is thrown, how long the streak waits, how slow the world gets) | the constants at the top of `src/entities/player/hero_combo.gd`. The wall slam: `SLAM_DAMAGE` in `src/entities/enemies/enemy.gd`. The streak in the HUD and its words of praise: `src/ui/hud/combo_meter.gd`. The sparks of a hit and the ring of light: `src/effects/hit_sparks.gd` and `shock_ring.gd`. The sounds (`heavy_swing`, `heavy_hit`, `perfect_dodge`, `fury`) are made by `raw_assets/audio/synth/make_sfx.py` |
| Loot that flies to the hero (from how far, how fast, the hop, the rising chime of coins) | `src/entities/pickups/coin_pickup.gd` (the constants at the top; **Pull Distance** and **Pull Speed** in the Inspector of `coin_pickup.tscn`) and `heart_pickup.gd` |
| The hero's animations | `assets/sprites/player/hero_frames.tres` (double-click it in Godot) and the `hero_*.png` strips next to it |
| Enemies and the bosses | `src/entities/enemies/`, `src/entities/bosses/` |
| The feats (their names, what each asks for) | `data/world/feats.json`; see "The feats page" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#23-the-feats-page). The banner: `src/ui/hud/feat_banner.gd`; the page: `src/ui/menus/feats_menu.gd`; the medals: `assets/ui/menus/feat_medal.png`, drawn by `raw_assets/ui/make_feat_art.py` |
| Elite creatures (how often, how much tougher, their reward) | `ELITE_CHANCE`, `ELITE_HEALTH`, `ELITE_XP` and `ELITE_COINS` at the top of `src/entities/enemies/enemy.gd`. A creature that must never be an elite: untick **Can Be Elite** on its scene's top node. The gold outline is `assets/shaders/elite_outline.gdshader`, the sparkles `src/effects/elite_glow.gd` |
| The escape from the falling ship (time, how often the ceiling falls, the shakes) | `src/main/ship_escape.gd`: Escape Time, Wreck Gap, Wreck Spread and Shake Gap at the top; the wreckage heaps are the ShipWreck nodes in `src/world/dungeons/dungeon_02_mothership_top.tscn` (move them, or change their Size) |
| The final boss (shield and eye times, attacks, wisps, health, the Kingstones breaking its shield) | `src/entities/bosses/overmind.tscn`: select the Overmind node, the values are in the Inspector. Which boss ends the game: `FINAL_BOSS` in `src/main/game.gd` |
| The boss health bar | `src/ui/hud/boss_bar.gd`. Any enemy with a **Boss Name** in the Inspector gets the bar while it is in the room |
| The small health bar over a creature (its size, colours, how fast the pale part drains) | the constants at the top of `src/entities/enemies/foe_health_bar.gd` |
| How creatures wind up before an attack (how much they crouch, shake and glow) | `_show_wind_up()` in `src/entities/enemies/enemy.gd`. The crystal walker's ram (how close the hero must be, how long the wind-up, how fast and how long the ram, the rest after it): `src/entities/enemies/foe_lunge.gd`. The bat's, the guard's and the sentry's wind-up: **Wind Time** / **Warn Time** in the Inspector of their scenes |
| The sprint after a dash and the burst of wind (how much faster, the trail) | the constants at the top of `src/entities/player/hero_sprint.gd` and `src/effects/dash_burst.gd` |
| The plunge in side-view rooms (how fast Hydra drops, the bounce, the damage, how far the landing shakes) | the constants at the top of `src/entities/player/hero_plunge.gd`. Its picture is the `plunge_side` pose in `raw_assets/sprites/make_hero.py` |
| Arrows in the streak and the power shot (from how many hits, how much harder) | `POWER_STREAK` and `POWER_DAMAGE` in `src/entities/player/hero_combo.gd`; the gold arrow: `src/entities/projectiles/arrow.gd` |
| The title card when a boss fight starts | `src/ui/hud/boss_intro.gd` (how long it stays, its colours). The words under the name are each boss's **Boss Title** in the Inspector |
| Sealing a boss room's exits (the red seal, its colour and message) | `src/world/room.gd` (`SEAL_COLOR`, `SEAL_MESSAGE`): every exit of a room with a living boss (a **Boss Name** and a **Boss Id**) gets a seal by itself |
| Portals and energy gates | Select the Portal or EnergyGate in its room. See "Portals and energy gates" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#16-portals-and-energy-gates) |
| What floats over a room (fireflies, spores, dust, embers, sparks, leaves) | Select the room's top node: **Ambience** in the Inspector. The specks themselves: `src/effects/ambience.gd` |
| Birds (how many in a room, how close the hero can come, how long they stay away) | How many: **Birds** on a room's top node (top-down rooms). How they behave: the values at the top of `src/effects/birds.gd`. Their pictures: `assets/sprites/effects/birds.png`, drawn by `raw_assets/sprites/make_bird_art.py`; their sounds: `chirp.wav` and `flap.wav` in `assets/audio/sfx/environment/` |
| Alien prowlers (the night hunters) | Where they are: the AlienProwler nodes in the fields, woods and shore rooms (top-down rooms only). How fast they stalk and pounce, how close they keep: select one for **Stalk Speed**, **Stalk Distance**, **Notice Distance** and **Pounce Speed**; how long they crouch and rest: the values at the top of `src/entities/enemies/alien_prowler.gd`. Health and coins: `src/entities/enemies/alien_prowler.tscn`. The picture: `raw_assets/sprites/make_prowler_art.py`; the growl: `growl.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
| The dog (where the stray hides, how it follows, what it smells, what lies buried) | The stray: StrayDog in `src/world/overworld/woods_top.tscn`; its words: `src/entities/npcs/stray_dog.tscn`. How fast it runs, how far it smells and how long it barks and digs: the values at the top of `src/entities/npcs/dog.gd`. The buried things: the DigSpot nodes in the village, fields, woods, shore, Hollow and Proving Ring rooms (`src/entities/objects/dig_spot.tscn`): select one for its **Pickup Id** (one of `SPOTS` in `src/entities/objects/dig_spot.gd`), **Item Id** and **Amount**. The quest: `dog` in `data/world/journal.json`. The pictures: `raw_assets/sprites/make_dog_art.py` (portrait: `raw_assets/ui/make_portraits.py`); the bark, whimper and digging: `bark.wav`, `whine.wav` and `dig.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
| Hedda the smith, alien scrap and the mail (the prices, how many plates, how fast they mend, which aliens leave scrap) | Hedda: HeddaSmith in `src/world/overworld/village_top.tscn`; what she says: `data/dialogue/hedda.json`. Her forge: Forge in the same room (`src/entities/objects/forge.tscn`; its glow, light and anvil: the values at the top of `forge.gd`). The prices: select IronMail, StarmetalMail, StarmetalEdge or ScrapTrade (the coins she gives for scrap: **Amount**) in the village, **Price** and **Scrap Price** (when one appears: **Shown If** and **Also Shown If**). How hard the Starmetal Edge hits: `_damage_factor()` in `src/entities/player/player.gd`; its violet swing: `_gild()` in the same script. How many plates and how fast they mend: `IRON_PLATES`, `STARMETAL_PLATES` and `MEND_TIME` in `src/core/armor.gd`. Which aliens leave scrap: select the enemy's top node in its scene, **Scrap Chance** in the Inspector (an elite leaves `ELITE_SCRAP`, in `src/entities/enemies/enemy.gd`). The quest: `smith` in `data/world/journal.json`. The pictures: `raw_assets/sprites/make_smithy_art.py` (Hedda: `make_villagers.py`; portrait: `raw_assets/ui/make_portraits.py`); the anvil, the clang, the scrap and the mending: `anvil.wav`, `armor_clang.wav`, `scrap_pickup.wav` and `plate_mend.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
| Sleeping in the cottage bed (the hours you wake at) | Select the Bed in `src/world/interiors/house_01_cottage_top.tscn`: **Night Hour** and **Morning Hour**. How long the screen stays dark, and the message: `src/entities/objects/bed.gd` |
| The farm (what grows, how many days each crop needs, what it sells for, which grow back) | `data/items/crops.json` (its `about` line explains every value). Seed and sprinkler prices: the ShopItems in `src/world/overworld/farm_top.tscn` (TurnipSeeds ... Sprinkler4). Where the field is: **Area** on the FarmField node of that room; where the sprinklers stand and how far they reach: `SPRINKLERS` and `SPRINKLER_REACH` in `src/core/farm.gd`. The prompt, frame and box at the top right: `src/entities/objects/farm_field.gd`; the shipping bin: `src/entities/objects/shipping_bin.gd`. The pictures: `raw_assets/sprites/make_farm_art.py` |
| The storage chest in the cottage (what it keeps, how many) | `GOODS` and `MAX_STORED` in `src/core/home.gd` (fish are kept by their ids from `data/items/fish.json`); the screen: `src/ui/home/storage_screen.gd` (`ROWS`, where things sit); where it stands: StorageChest in `src/world/interiors/house_01_cottage_top.tscn`; its picture: `raw_assets/sprites/make_home_art.py` |
| The trophy cabinet (what earns each trophy, what it is called, where it stands) | `EARNED_BY` (a boss's id or an item id), `NAMES` and `SPOTS` at the top of `src/entities/objects/trophy_shelf.gd`; where the cabinet stands: TrophyShelf in `src/world/interiors/house_01_cottage_top.tscn`; the pictures: `raw_assets/sprites/make_trophy_art.py` (move its `SLOTS` and the script's `SPOTS` together) |
| Vesper and the fallen stars (the shards, the Moon Pendant) | Vesper: VesperStargazer in `src/world/overworld/village_top.tscn` (**Night Only**, and the gift settings); what Vesper says: `data/dialogue/vesper.json`; the quest on the QUESTS page: `stars` in `data/world/journal.json`. The shards: the StarShard nodes in the fields, woods and shore rooms (`src/entities/pickups/star_shard.tscn`, each with its own **Pickup Id**); their message and glow: `src/entities/pickups/star_shard.gd`. How much harder the pendant strikes: `moon_bonus` in `src/core/day_night.gd`. The sun or moon on the HUD: `src/ui/hud/day_clock.gd` |
| Day and night (how long a day is, when dusk and dawn come, how dark the night is) | How long and when: `DAY_LENGTH`, `START_HOUR`, `DUSK` and `DAWN` in `src/core/day_night.gd`. How it looks (how dark, its colours, how far the hero sees, the fireflies): the values at the top of `src/effects/night.gd`. The lamps by the house doors: `light_radius` in `src/entities/objects/house.gd`. The night tune: `NIGHT_MUSIC` and `NIGHT_MUSIC_FADE` in `src/effects/night.gd` (the tune is `night_theme` in `raw_assets/audio/synth/make_music.py`). The crickets and the owl: how loud and how often at the top of `src/effects/night.gd`; the sounds are `crickets.wav` and `owl.wav` in `assets/audio/sfx/environment/`, made by `raw_assets/audio/synth/make_sfx.py`. Where it gets dark: tick **Outdoors** on a room's top node. Elites at night: `ELITE_NIGHT_CHANCE` in `src/entities/enemies/enemy.gd`; fish at night: `night` and `night_chance` in `data/items/fish.json` |
| Rain showers (how often, how long, how heavy, the lightning) | How often and how long: `CHECK_TIME`, `RAIN_CHANCE` and `RAIN_TIME` in `src/core/weather.gd`. The rain itself (how many streaks, how dark the sky gets, how often lightning strikes, how loud it is): the values at the top of `src/effects/rain.gd`. Where it rains: tick **Outdoors** on a room's top node |
| Rooms (tiles, enemies, chests, exits) | `src/world/`; see "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| The island rooms (their maps, and who and what stands where) | the room plans in `raw_assets/maps/` (one `.py` file per room); then run `python3 raw_assets/maps/build_rooms.py <room>`, which writes the room scene again. The tiles: `raw_assets/sprites/make_island_tiles.py` (section 11 of `docs/ASSET_GUIDE.md`) |
| How the outdoor ground is shaded (the wavy borders between grounds, the wall faces, the shadows, the little details over plain ground) | What each tile is: **terrain** and **raised** in the Custom Data of `assets/tilesets/overworld/overworld_top.tres`; which ground runs onto which (`HEIGHTS`) and how often a detail shows (`DETAIL_CHANCE`): `src/world/tile_shading.gd`; the pictures: `raw_assets/sprites/make_terrain_edges_art.py`. See the tile sheets in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md) |
| The shadows things cast on the ground, the cloud shadows, see-through trees and houses | They come by themselves in every top-down room. How dark, how long and where they point through the day: the constants at the top of `src/effects/sun_shadows.gd` (`DAY_STRENGTH`, `LONG`, `SHORT`, `MORNING_ANGLE`, `EVENING_ANGLE` ...). One thing's own shadow: select its top node and use the group `no_shadow` or the Metadata `shadow_height` / `shadow_lift` (see "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built)). Clouds (how dark, how fast): `src/effects/cloud_shadows.gd`; their picture: `raw_assets/sprites/make_cloud_shadow_art.py`. How tall a thing must be to turn see-through and how see-through it gets: `MIN_HEIGHT` and `FADED` in `src/effects/see_through.gd`. How high a thrown creature flies: `THROW_HEIGHT` in `src/entities/enemies/enemy.gd` |
| House interiors | `src/world/interiors/`. A house's door: select the House in the village and set Interior Room, Locked and Door Id in the Inspector |
| What a chest holds | Select the chest in its room: Item Id (`sword`, `bow`, `coins`, `key`, `potion`, `bombs`, `heart_container`, `heart_piece`, `sword_upgrade`, `bow_upgrade`, `shield`, `lucky_charm`, `wind_boots`, `lantern`, `quiver`, `bomb_bag`, `fishing_rod`, `feather_cloak`, `mail`) and Amount |
| A quest for beating every enemy in a room | Select the room's top node: **Clear Flag** and **Clear Message**. See "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| The burrower (how fast it tunnels, how long it stays up) and the forest trees | `src/entities/enemies/alien_burrower.tscn` and `src/entities/objects/forest_tree.tscn`: the values are in the Inspector |
| Updrafts and the feather cloak (side-view rooms) | `src/entities/objects/updraft.tscn`; select an Updraft in its room for its **Size** (the wind's width and height; the node sits at the vent, in the middle of the bottom edge), **Lift**, **Show Vent** (off: no vent, as for the heat over the Old Mine's lava) and **Streak Color**. How slowly a gliding hero sinks and how hard the wind pushes: the constants at the top of `src/entities/player/hero_glide.gd`. See "Updrafts" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| Springboards (side-view rooms) | `src/entities/objects/springboard.tscn`; select one in its room for **Bounce Speed** and **Jump Boost**. See "Springboards" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| Lifts and rotten planks (side-view rooms) | `src/entities/objects/moving_platform.tscn` (select a MovingPlatform in its room: **Travel**, Trip Time, Wait Time) and `crumbling_platform.tscn` (Shake Time, Return Time). See "Lifts and rotten planks" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| The Burrower Queen (health, speed, how long she stays up, how many burrowers she calls) | `src/entities/bosses/burrower_queen.tscn`: the values are in the Inspector. What the screen says when a boss falls: `BOSS_MESSAGES` in `src/main/game.gd` |
| Pieces of heart | `src/entities/pickups/heart_piece.tscn`; drag it into a room's `Actors` and give it a **Pickup Id** no other pickup uses. Keep the number of pieces a multiple of four. How many make a heart: `PIECES_PER_HEART` in `src/autoload/game_state.gd` |
| Bombs (fuse, blast size, damage) | `src/entities/projectiles/bomb.tscn`: select the Bomb node, the values are in the Inspector |
| Push-block puzzles (stones, sockets) | `src/entities/objects/push_block.tscn` and `block_socket.tscn`. See "Push-block puzzles" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#17-push-block-puzzles) |
| Alien pods (the captured knights) | `src/entities/objects/alien_pod.tscn`. Select an AlienPod on the mothership: Pod Id, Knight (which of the five sleeps inside), Hits, Gift Item, Gift Amount and Freed Message. The knight by the portal whose Shown If is the Pod Id appears when it breaks. See "Alien pods" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#16-portals-and-energy-gates) |
| Pots and alien canisters | `src/entities/objects/pot.tscn`. Select a Pot in its room to change its Picture, shard colour and the chances of a heart or a coin. Every heart and coin that enemies, plants and pots leave behind comes from `src/core/loot.gd` |
| Cracked walls (secrets) | Select the CrackedWall in its room: Wall Id and Picture. See "Bombs and cracked walls" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#15-bombs-and-cracked-walls) |
| Shop prices | Select the ShopItem in its room (Tobin's store, Hedda's forge in the village ...): Item Id, Amount and Price. Its tip takes the item's name and words from `data/world/items.json`; **Tip Name** and **Tip Text** in the Inspector replace them (the fish stew in the tavern uses them). How near the hero must stand for a tip: `NEAR` in `src/ui/hud/world_tip.gd` |
| The HUD's tips (what pointing the mouse at the hearts, counters, bars and slots says) | `src/ui/hud/hud_tips.gd` (the words: the constants at the top; the items' names and words come from `data/world/items.json`); the tip box itself: `src/ui/hud/world_tip.gd` and `src/ui/menus/info_tip.gd` |
| Items and their messages | `src/core/items.gd` |
| The lucky charm (how much more often hearts drop) | `CHARM_FACTOR` and `CHARM_MAX_CHANCE` in `src/core/loot.gd` |
| The wind boots (how much faster, how much sooner the dash is ready) | `WIND_BOOTS_SPEED` and `WIND_BOOTS_DASH_COOLDOWN` in `src/core/items.gd` |
| Dark rooms (how dark, how far the hero sees with and without the lantern) | Tick **Dark** on a room's top node. How dark: **Strength** in `src/effects/darkness.gd`; how far the hero sees: `HERO_RADIUS` and `LANTERN_RADIUS` there |
| Fishing (the fish, what each is worth, in which waters it bites, how often, how hard it pulls) | `data/items/fish.json` (its `about` line explains every value). Which water a room has: **Water Kind** on the room's top node (fresh, sea, alien or deep). How long a bite takes, the perfect hook, the balance bar (how fast the green moves, how fast the catch bar fills and drains), the runs (how often, how many presses) and what the golden hook and sturdy line change: the constants at the top of `src/ui/fishing/fishing_game.gd` (a fish's `speed` in `fish.json` makes it swim faster, give less time to hook it and need more presses in a run; its `zone` sets the size of the green part). Casting by any water (how far the line reaches, how near a creature may be): the constants at the top of `src/entities/objects/fishing_line.gd`. A fishing spot: `src/entities/objects/fishing_spot.tscn` (its Talk lines are shown while the hero has no rod). The bag: `src/core/fish_bag.gd` (how many of one kind it holds, what the waters are called) and the FISH page of the HERO screen, `src/ui/menus/fish_page.gd`. Who buys fish: tick **Buys Catch** on a villager |
| The card game in the Salty Gull (what a game costs, the pots, the cards) | `STAKE`, `POTS`, `LOWEST` and `HIGHEST` at the top of `src/ui/cards/card_game.gd`; Marlow's rules: Talk on MarlowDealer in `src/world/interiors/house_04_tavern_top.tscn` (his scene is `src/entities/npcs/card_dealer.tscn`) |
| The casino's slot machines (what a pull costs, the reels, what three of a kind pays) | `BET`, `STRIP` (the symbols on each reel, in order) and `PAYS` (one number per symbol: cherry, bell, coin, clover, star, crystal) at the top of `src/ui/cards/slot_game.gd`; the gold machines: Stakes on GoldSlot1-3 in `src/world/interiors/house_07_casino_top.tscn` |
| The colours of the art (one bright shared palette of 84 colours) | `raw_assets/palette/starfall_palette.gpl` (open it in your paint program, or edit a colour's line); after drawing or changing a picture run `python3 raw_assets/palette/apply_palette.py <its folder>`, which moves it onto the palette and calms the tile textures (section 11 of `docs/ASSET_GUIDE.md`) |
| The furniture (names, prices, sizes, which ones are solid, what the cottage starts with) | `data/world/furniture.json`: one entry per piece in `pieces` (`kind` is floor, rug or wall; `size` in tiles; `region` its place in `assets/sprites/objects/furniture.png`), and `starter`, where each piece of the first furniture stands (column, row); redraw the pictures with `raw_assets/sprites/make_furniture_art.py` |
| Where furniture may go in the cottage | HomeDecor in `src/world/interiors/house_01_cottage_top.tscn`: `area` (the floor tiles, column, row, width, height), `wall_tile` (the plain wall panel paintings hang on) and `reserved` (wall tiles kept bare); the planning desk: PlanDesk in the same scene; the rules and the red messages: `src/entities/objects/home_decor.gd` |
| The casino's blackjack (what a hand costs, when the dealer stops) | `BET` and `DEALER_STANDS` at the top of `src/ui/cards/blackjack_game.gd`; the purple High or Low table's stakes: Stakes on HighLowTable in `src/world/interiors/house_07_casino_top.tscn` |
| Archery ranges (the clock, the prize) | `src/entities/objects/archery_range.tscn` and `archery_target.tscn`; select the ArcheryRange in the Whispering Woods for its **Range Id**, **Time Limit** and **Reward Item**. See "Archery ranges" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| Trials of strength (the gong, its waves of foes and the doors it shuts) | `src/entities/objects/trial_gong.tscn`; select the TrialGong in its room (`src/world/overworld/ring_top.tscn`) for its **Trial Id**, **Waves** and **Doors**. The silver ChampionGong there is the Champion's Trial after the end: **Appears After**, **Start Message**, **Music** and **Prize Item** (the Champion's Crest); its bosses are in ChampionWave1 to ChampionWave3, each with an empty **Boss Id**. How fast the crest mends a heart: `mend_time` in `src/autoload/hero_stats.gd`. See "Trials: a gong and waves of foes" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| Braziers (how far their light reaches) | `src/entities/objects/brazier.tscn`; select a Brazier in its room for its **Brazier Id**. See "Dark rooms and braziers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| Alien eggs and hatchlings (how often an egg hatches, how many of its brood at once, how fast a hatchling runs) | `src/entities/enemies/alien_egg.tscn` and `alien_hatchling.tscn`: the values are in the Inspector |
| Batting orbs back (how much faster, how long and how hard a batted orb flies) | `BATTED_SPEEDUP`, `BATTED_LIFETIME` and `BATTED_DAMAGE` in `src/entities/projectiles/enemy_shot.gd`. A kind of shot that cannot be batted: untick **Can Bat Back** on its scene's top node (as on `src/entities/projectiles/ground_wave.tscn`); the golden orb: `raw_assets/sprites/make_batted_orb_art.py`; the ting: `orb_deflect.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
| The shield (which shots it stops, how wide its front is) | `src/entities/player/hero_shield.gd`; the flash it shows: `src/effects/shield_flash.gd` |
| Aiming the bow: exactly at the mouse pointer, or in eight directions with keys (how long a diagonal is kept after its keys are let go) | `src/entities/player/hero_bow.gd`. The arrow turned 32 ways: `assets/sprites/weapons/arrow_turns.png` (drawn by `raw_assets/sprites/make_arrow_art.py`) |
| Walking smoothly (sliding round wall corners, even diagonal steps) | `src/entities/player/hero_walk.gd` |
| Blood and gore (how much blood, how many pieces, how far it flies, the hero's blood) | `src/effects/gore.gd`; a boss's last moments before it bursts (how long, how much it shakes): `src/effects/boss_fall.gd`; the flying drops and pieces: `src/effects/blood_spray.gd`; the stains left in a room (how many at most): `src/effects/blood_stains.gd`. Each enemy's blood: select the enemy's top node in its scene, **Blood Color** in the Inspector (Alpha 0: no blood) |
| Button names, changing buttons, saving them | `src/core/controls.gd` |
| Full screen, crosshair pointer | `src/autoload/settings.gd` |
| Sound effects, music, volumes | `src/autoload/sound.gd` and `assets/audio/`; a room's music: select its top node, **Music** in the Inspector. See "Sound and music" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#13-sound-and-music) |
| Remaking the sounds and tunes | `raw_assets/audio/synth/` (Python scripts; its README explains them) |
| Hearts at the start, pieces of heart, coins, keys, potions, saving and loading the adventure | `src/autoload/game_state.gd` |
| Save slots (how many, their file names, what a slot line on the title says) | `src/core/save_slots.gd`; the slot screens of the title: `src/main/main.gd` |
| Levels and stats (XP per level, the highest level and rank, stamina, what a dash and a spin cost, the chances of a critical hit and a block) | the constants at the top of `src/autoload/hero_stats.gd`. The XP a creature gives: select the enemy's top node in its scene, **Xp Reward** in the Inspector (-1: 5 XP for each of its hearts, 10 for a boss; `XP_PER_HEART` in `src/entities/enemies/enemy.gd`). The HERO page of the HERO screen: `src/ui/menus/hero_page.gd` (what each stat row and tip says, its colour and icon: the constants at the top; the stamina icon is drawn by `raw_assets/ui/make_stat_icons.py`); the burst of light at a new level: `src/effects/level_up_burst.gd`; the level and bars in the HUD: `src/ui/hud/hud_stats.gd` |
| The room a new game starts in | `src/autoload/room_manager.gd` |
| The bounty board's jobs (which creatures, how many, the coins and XP) | `data/world/bounties.json`, one bounty after another; the board is `src/entities/objects/bounty_board.tscn` (in the village), the rules `src/core/bounties.gd` |
| Villagers and what they say | Select the villager in its room: Speaker Name, Picture, Talk, and Later If / Later Talk and Last If / Last Talk for what they say further on. A villager with a lot to say over the story (Elder Wren, Mira, Pip, Orla the seer, Captain Corwin) uses a **Dialogue File** instead: `data/dialogue/elder_wren.json`, `mira.json`, `pip.json`, `orla_seer.json` and `corwin.json`, each a list of stages from the start of the story to its end (after the escape too). The five knights in the village after the end are villagers with **Shown If** `ship_escaped`. The scene is `src/entities/npcs/villager.tscn`; see "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The Crypt Warden (health, speeds, how close it swings and how much it hurts, how many hatchlings it calls) | `src/entities/bosses/crypt_warden.tscn`: the values are in the Inspector. Select the CryptWarden in the crypt for **Wakes After** (the braziers that wake it). Captain Aldric is the villager CaptainAldric next to it (**Shown If** the Warden is beaten); his picture and portrait are `knight.png`. The Warden's picture is drawn by `raw_assets/sprites/make_warden_art.py` |
| The three Kingstones (where they lie, their messages, the portal that waits for them) | The Earth and Sea stones are Kingstones in their rooms (`src/entities/pickups/kingstone.tscn`: **Item Id**, **Appears After**); the Sun stone is Captain Aldric's gift (**Gift Item** of CaptainAldric in the crypt); their messages and icons: `src/core/items.gd`; the pictures are drawn by `raw_assets/sprites/make_kingstone_art.py`. The portal in the lair: select it for **Needs Items** and **Locked Message** (and **Gone After**, which closes it for good once the hero has escaped the falling ship). The story they belong to: [docs/STORY.md](docs/STORY.md) |
| Orla the seer's hints and price | The hints are the `hints` list in `data/world/journal.json` (easiest first, one per secret and piece of heart; each one's `where` is also the place the scout eye marks on the map). Her price and lines: select OrlaSeer in the village (**Price**, **First Talk**, **Poor Talk**, **Done Talk**; what she says before each paid hint follows the story, from `data/dialogue/orla_seer.json`, her **Dialogue File**); the scene is `src/entities/npcs/fortune_teller.tscn`. See "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The dialogue box | `src/ui/dialogue/` (how fast the mouth moves and how often the portraits blink: the constants at the top of `dialogue_box.gd`) |
| The villagers' portraits | `assets/ui/portraits/`, drawn by `raw_assets/ui/make_portraits.py`; a portrait has the file name of the villager's picture. See "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The map in the pause menu (where each place sits, the ways between them) | `data/world/world_map.json`; see "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| A room that changes after the end (the Green Fields, the rockfall on the Sunny Shore) | the RoomChange node in `src/world/overworld/fields_top.tscn` (also in the woods and the Hollow): **After**, **Tile Swaps**, **New Name**, **New Background Color**, **New Ambience** and **New Music**; on the shore (`beach_top.tscn`) its **Removes** takes away the two boulders Rockfall and Rockfall2; the script is `src/world/room_change.gd`. See "A room that changes later" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| The Fallen Ship (the wreck east of the shore after the end) | `src/world/overworld/fallen_ship_top.tscn`: its foes, chests and burning heaps of hull (ShipWreck nodes with **Escape Only** off, so they stay). The scout eye's message and icon: `src/core/items.gd` (the icon is drawn by `raw_assets/ui/make_scout_eye_icon.py`); the sparkles it puts on the map: `src/ui/menus/world_map.gd` |
| Waystones (fast travel from the map) | `src/entities/objects/waystone.tscn`; see "Waystones" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#19-waystones) |
| The creature book (names, tips, which picture is shown) | `data/world/bestiary.json`; see "The creature book" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#20-the-creature-book) |
| The quests in the pause menu, and which secrets and pieces of heart are counted | `data/world/journal.json`; see "The quest journal" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#18-the-quest-journal) |
| Lost things for side quests (Old Nell's shell) | `src/entities/pickups/quest_item.tscn`: Item Flag, Picture, Message. See "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The letters of all text (the font, its outline and shading, the big title letters) | `assets/fonts/pixel_font_5x7.png`, drawn by `raw_assets/ui/make_font.py`; how it is drawn: `src/ui/pixel_text.gd`. See "The font" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md). Big letters on a text node: tick **Big** in the Inspector |
| Title screen, HUD, pause menu, Controls menu, map, QUESTS page, victory screen | `src/main/main.tscn`, `src/ui/hud/`, `src/ui/menus/` |
| The HERO screen (Tab): its tabs, the tip, the bar of keys, and its seven pages | `src/ui/menus/hero_screen.tscn` and `hero_screen.gd` (tabs, keys, moving the focus), `info_tip.gd` (the tip), `screen_page.gd` (what every page shares), `hero_page.gd`, `items_page.gd`, `upgrades_page.gd`, `quests_page.gd`, `fish_page.gd`, `creatures_page.gd`, `feats_page.gd`. The names, words and where-to-look hints of the items, and the UPGRADES cards: `data/world/items.json`. The pictures of the tabs and the pause menu: `raw_assets/ui/make_ui_icons.py` |
| The opening story (its pictures and text) | `data/dialogue/story_intro.json`; see "The opening story" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#21-the-opening-story) |
| The ending pages after the final boss (their pictures and text) | `data/dialogue/story_ending.json`, shown by `src/ui/menus/story_ending.tscn`; see the same section |

The art is a mix of your two sprite sheets (cut into single pictures; the
hero posed into animation frames, your first five monsters drawn again at full
detail with animation frames) and
placeholder pieces drawn in the same colours. Replace any picture by saving a
new one over it with the same name and size;
[docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#11-the-art-of-the-base-game) lists
them.

## Folder map

| Folder | What lives there | Used by Godot? |
|---|---|---|
| `assets/` | Finished, game-ready media: sprites, tilesets, backgrounds, UI art, audio, video, icon and store art, fonts, shaders | yes |
| `src/` | Everything built inside Godot: scenes (`.tscn`) with their scripts (`.gd`) next to them | yes |
| `data/` | Game data: item, ability and enemy definitions, dialogue, translations | yes |
| `tests/` | Automated game tests: they play the game without a window and check that it works | yes |
| `addons/` | Third-party Godot plugins | yes |
| `raw_assets/` | Editable working files (Aseprite, Photoshop, Krita, audio projects) | no, ignored |
| `docs/` | Documentation | no, ignored |
| `tools/` | The health-check scripts | no, ignored |
| `builds/` | Exported builds of the game, in `windows/` and `linux/` (never committed) | no, ignored |

The full list, with every sub-folder, the file types each one accepts and
example file names, is in
[docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md).

## Golden rules

Six habits that prevent the most common ways a Godot project breaks.

1. **Use Godot 4.7.2 only.** Do not open the project with another version.
2. **Move, rename, duplicate and delete game files inside Godot**, in the
   FileSystem dock (right-click the file). Never do it in Windows Explorer or
   Finder: Godot would lose track of the file and everything that uses it.
3. **Name everything in lowercase with underscores**: `player_walk.png`, not
   `Player Walk.PNG`. Capital letters can work on your PC and still fail in the
   exported game.
4. **Put every file in its folder.** Finished media goes in `assets/`, working
   files in `raw_assets/`, scenes and scripts in `src/`, data in `data/`.
5. **Commit the `.import` and `.uid` files** Godot creates next to your files.
   Never commit the `.godot` folder or anything inside `builds/`.
6. **Run the health check before you commit**, and do not commit while it
   reports errors.

## Health check

The health check reads the whole project and reports misnamed or misplaced
files, broken links between files, damaged files and similar problems. Every
problem comes with a plain explanation and the way to fix it.

Run it from the project folder (the folder that holds `project.godot`):

| System | Command |
|---|---|
| Windows | `py -3 tools/validate_project.py` |
| macOS, Linux | `python3 tools/validate_project.py` |

It needs Python 3.8 or newer and nothing else. The last line is the verdict:

```text
RESULT: PASS - no problems found.
```

`RESULT: FAIL` means there are errors; each one is listed above the verdict
with a `what:` line and a `fix:` line.

To run every check at once (folder check, health check, script style and, if
Godot is installed where the script can find it, a real engine test), use:

```text
bash tools/check_all.sh
```

On Windows, run that line in Git Bash, which is installed together with Git
for Windows.

### One-time setup

Run this once after downloading the project. From then on the health check
runs by itself before every commit and stops the commit if it finds errors.
Remarks about script tidiness are only shown as notes; they never stop a
commit.

| System | Command |
|---|---|
| Windows | `tools\setup_dev.bat` (double-click works too) |
| macOS, Linux | `bash tools/setup_dev.sh` |

It also installs the script style tools. If Python may not install them for
your user, it makes a private `.venv` folder inside the project for them; git
ignores that folder.

### Checks on GitHub

After every push GitHub runs three checks. See the **Actions** tab of the
repository.

| Check | Means |
|---|---|
| Project checks (structure, names, links) | The same health and folder checks as on your PC |
| Code style (tidiness only, cannot break the game) | Never red; at most a yellow warning |
| Godot engine (import, load every file, run, export) | The real Godot 4.7.2 imports the project, loads every file, starts the game, tests an export, and runs the game tests (it plays the game and checks walking, chests, sword, bow, exits, hazards, the cave, every boss, the portal and game over) |

The Godot check also takes pictures of the title screen, every room and the
pause menu. Open
the run in the **Actions** tab and download **screenshots** under
"Artifacts" to look at the game without opening Godot.

What to do when one is red:
[docs/BUILD_SAFETY.md](docs/BUILD_SAFETY.md#automatic-checks-on-github-ci).

## Making a playable build

Exporting turns the project into a game a friend can start without Godot.
Presets for Windows and Linux are ready. Install Godot's export templates once
(**Editor > Manage Export Templates...**), then use **Project > Export...**.
The step-by-step guide is in
[docs/BUILD_SAFETY.md](docs/BUILD_SAFETY.md#exporting-the-game-making-the-playable-build).

## Choices that are yours to change

These were set up as sensible starting points. None of them is final.

| Choice | Starting point | Where to change it |
|---|---|---|
| Screen size the game is drawn at | 640 x 360 pixels, enlarged by whole numbers | Project Settings > Display > Window. Decide early: art is drawn for it ([ASSET_GUIDE.md](docs/ASSET_GUIDE.md#4-pixel-art-settings)) |
| Tile size | 32 x 32 pixels (the tile sets and rooms use it) | Your art and TileSets. Changing it again means rebuilding the rooms |
| The game's name | "Starfall Kingdom" (the title screen shows it). Saves made while it was called "RPG Game" are copied over on the first start (`src/core/old_saves.gd`) | Project Settings > Application > Config > Name. Godot keeps saves in a folder named after the game, so a new name starts with no saves unless `src/core/old_saves.gd` copies them |
| The hero | The blue-haired armoured hero from your updated sheet and your Hydra sketch, animated from the front, the back and the side (stand, walk, sword, bow; jump and fall in side-view rooms): a white armoured suit, a dark shoulder plate, chest vents, arm diamonds, dark gloves and bracers, steel-blue gold-banded boots, a face you can see with cheek marks, and a steel sword with a blue gem. Smooth 8-frame walks and a 4-frame swing | Change the colours or poses in `raw_assets/sprites/make_hero.py` and run it again, or redraw the frames in `assets/sprites/player/hero_*.png`, see [ASSET_GUIDE.md](docs/ASSET_GUIDE.md#11-the-art-of-the-base-game) |
| Strict script typing | A script without types does not run | `project.godot`, see [BUILD_SAFETY.md](docs/BUILD_SAFETY.md#strict-script-typing) |
| Area folders | `overworld`, `dungeons`, `interiors`, `caves`; rooms named `_top` or `_side` | `tools/project_layout.json`, see "Renaming or removing a folder" in [PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md) |
| Export presets | Windows and Linux | **Project > Export...** in Godot |
| Script style rules | gdlint defaults, unused arguments allowed; never stops a commit or turns GitHub red | `.gdlintrc` |

## More documentation

| Read this | When |
|---|---|
| [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md) | You have a new sprite, sound, font or other file and want to add it, or you need to rename or move something |
| [docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md) | You want the complete folder list, or you need a new folder |
| [docs/BUILD_SAFETY.md](docs/BUILD_SAFETY.md) | A check failed, something broke, you want to export the game, or you want to know what each safety check does |
| [docs/CREDITS.md](docs/CREDITS.md) | You added art, sound, a font or a plugin made by someone else |
| [CLAUDE.md](CLAUDE.md) | Working rules for Claude Code sessions in this project |
