# Starfall Kingdom

An original 2D pixel-art action-adventure, seen from above. It is built with
the Godot engine, version 4.7.2, and written in GDScript.

Welcome to the Starfall Isles, a sunny archipelago. Long ago a star fell into
the sea, and its heart became the Sunstone, the lamp of the Great Lighthouse
of Sunhaven that keeps the storms away. One night the Storm Corsairs of
Captain Vex sail in under black sails, smash the lamp and break the Sunstone
into three Sun Shards. You play Hydra, a young harbor guard of Sunhaven, who
sets out to bring the shards home before the storms come back for good.

The whole story can be played, from the first screen to the ending. Hearth
Isle holds the harbor town of Sunhaven with its shops, inn, tavern, casino
and docks, Hydra's cottage and farm, and Palm Shore with the first
creatures to fight. Rowing boats go out to Verdant Isle, Coral Isle and
Ember Isle, each with a temple and its boss, then to the corsairs' fort on
Blackgale Rock, and last into the Eye of the Storm. Fishing, farming,
decorating the cottage, cards, bounties and much more are there on the way.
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
| OK / DASH (goes on in talks, fishing and cards; out and about it dashes) | Space or Z | A |
| Dash (a quick dodge that uses stamina; nothing can hurt you while dashing) | Shift or L | Right shoulder (R1/RB) |
| Swing the sword (three quick swings are a combo; the third is a heavy finisher) | Left click, J or X | X |
| Dash strike: the sword button during a dash, or right after it | Shift, then Left click | R1/RB, then X |
| Sprint: keep holding the direction when a dash ends | Shift while moving, keep holding | R1/RB while moving, keep holding |
| Farm (in the field of Hydra's farm): till, plant, water or pick the patch in front of you | Left click, J or X | X |
| Spin attack (uses stamina): after a swing keep holding the sword button; let go once the hero flashes | hold Left click, J or X | hold X |
| Shoot an arrow (once you have the bow) | Right click, K or C | B |
| Set down a bomb (once you have some) | E or I | Y |
| Throw the corsair grapple (once you have it) | Q or F | Left shoulder (L1/LB) |
| HERO screen: your level and stats, items, upgrades, quests, fish and more (see below) | Tab | Back / Select |
| Pause menu | Esc or P | Start |
| Controls menu (on the title screen and in the pause menu) | C | |
| Full screen on or off | F11 or Alt+Enter | |

With the mouse, point and click: the sword swings towards the crosshair (in
the nearest of the four directions) and a right click shoots an arrow exactly
at the crosshair, at any angle and anywhere on the screen. The hero turns the
nearest way. With keys and the gamepad the sword swings the way the hero
faces, and arrows fly the way the hero walks, diagonals too: hold up and
right together and the arrow flies up and to the right. Let go of the two
keys and the hero keeps aiming that way, even if one key comes up a moment
before the other.

**Batting shots back:** swing the sword (or spin) just as a creature's shot
reaches you and it flies back the way it came, faster and golden, with a
ting. A batted shot never hurts you, and the first creature it hits takes as
much as two blows of a plain sword. The seeds of snapjaw plants, the globs of
burrowing vines and the shots of corsair gunners can all be paid back this
way (those creatures live on Verdant Isle and Blackgale); only a shockwave
rolling along the ground cannot be batted. Guard Oswin in Sunhaven knows the
trick.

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
it crouches, shakes and glows red for a moment. Sand crabs then ram you,
gulls dive, cinder bats swoop, shellbacks and corsairs bash with their
shields, and snapjaws and gunners fire. Hit a crab while it winds up and the
attack is broken off.

**Loot:** coins and hearts hop out of a beaten creature or a broken pot and
fly to you when you come near, faster and faster. Coins picked up one after
another ring higher and higher, and the coin counter jumps.

**Light and shadow:** everything that stands on the ground casts a shadow
away from the light: you, the creatures, the villagers, trees, houses, pots,
even a coin in the air. Outdoors the light is the sun: shadows are long in
the morning, short at noon and long again towards the evening, the moon
casts faint ones, and the shadows of clouds drift over the land by day. A
palm or a house you walk behind turns see-through so you never lose sight of
yourself, and a creature thrown by the finisher flies in an arc over its own
shadow.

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
everywhere before it bursts. The blood that lands stays on the floor until
you leave the room. Every creature bleeds its own colour: gulls, shellbacks
and corsairs red, sand crabs orange, the jungle plants green, the ember
creatures a glowing orange, glow jellies pale blue and the shade panther
purple. Switch BLOOD off under OPTIONS for none of it.

**Weather:** now and then a shower of rain passes over the isles. Outdoors
the sky darkens, rain slants down, drops splash on the ground and you hear it
pour; in a heavy shower lightning flashes and thunder rolls a moment later.
Houses stay dry. The rain keeps falling while the world waits (talking,
fishing, the pause menu), and fish bite best in it.
A shower lasts a minute or two and then moves on; the weather is not
saved, so every adventure starts under a dry sky.

**Day and night:** the sun goes round as you play. An adventure starts at
eight in the morning and a whole day lasts 24 minutes of play (an hour is a
minute); the clock stops in the pause menu and is saved with the game. At
dusk the outdoor areas glow warm, then turn blue and dim; at night only the
ground round you is lit (much further, and warm, with the lantern), lamps
shine by the house doors and woken waystones glow. Fireflies come out,
crickets chirp (a shower hushes them), an owl hoots now and then, a soft
night tune slowly takes over from the area's music (it comes back at dawn),
the birds roost, the shade panther comes out to hunt (see below), elites
appear twice as often, and silver eels bite best in the dark. Dawn makes it
light again. Inside the houses nothing changes. The map in the pause menu
shows the part of the day, and a little picture next to the counters at the
top of the screen shows it too: a sun by day, a low sun at dusk and dawn, a
moon at night.

**The shade panther:** at night (never by day) a long, dark cat hunts on
Palm Shore. Away from the light you only see its glowing eyes. The panther
circles you, then crouches with a growl as its eyes turn red: step aside,
because next it pounces straight at you. After a pounce it stands still for
a moment; strike then. Three blows beat it.

**The fallen stars:** at night (never by day) Vesper the stargazer stands
out on the lighthouse point in Sunhaven, watching the sky. Three star shards
fell on Hearth Isle: one in Sunhaven, one on Hydra's farm and one on Palm
Shore. They glow, and can be picked up, only at night. Bring all three to
Vesper for the **Moon Pendant**: at night, in the outdoor areas, every blow
of your sword and your spin attack does one more damage. The QUESTS page
follows along.

**A dog of your own:** a scruffy stray dog hides in the ferns on the
clifftop of Palm Shore, whimpering. Pet it (the sword button next to it) and
it comes along: from then on it trots after you in every room and sits down
when you stop. Its nose is keen. When you come near something buried, it
runs there and digs it up: five things lie buried, one in Sunhaven, one on
Palm Shore, one on Coral Isle and one on Ember Isle (coins), and one on
Verdant Isle (a piece of heart). The QUESTS page counts them. A sixth, the
corsairs' hoard, stays hidden even from the dog until you have Captain
Vex's chart.
Near a piece of heart or a cracked wall it sits and barks. It never gets
lost: if it falls far behind, it is back at your side at once.

**Hedda the smith:** Hedda keeps a forge in its own yard in the north-east
of Sunhaven; you hear the anvil ring as you come near. Beaten foes sometimes
leave **scrap**, a twisted bit of old iron (an elite always leaves three).
It flies to you like a coin, and from then on a scrap counter shows next to
the others under the hearts. For 5 scrap and 50 coins Hedda forges **iron
mail**: a steel plate, drawn after your hearts, takes a heart's worth of a
blow for you, with a CLANG! instead of blood. A plate knocked away mends by
itself after 8 seconds without a blow. For 15 scrap and 120 coins more Hedda
tempers it into **starmetal mail**, with two plates. After that Hedda buys
your spare scrap: 30 coins for every 5 pieces, and if you own the Golden
Edge, offers to temper it too: for 20 scrap and 150 coins it becomes the
**Starmetal Edge**, which hits three times as hard as the plain sword, and
its swing glows violet. The QUESTS page follows along. Your scrap is saved
with the game, and every plate is back in place when you load it.

**Birds:** little sparrows, robins and bluebirds peck about in Sunhaven, on
the farm and on Palm Shore. They hop and chirp, and flutter off with their
flock when you (or a creature) come near; a while later they land again
somewhere else. They fly off when it rains and stay away until it is dry,
and sleep at night.

**Elite creatures:** now and then one ordinary creature in a room is an
elite: it glows gold with sparkles rising round it, and "ELITE!" pops up
over it as you come in. An elite has three times the health of its kind,
hurts a heart more and is harder to push back, but gives four times the XP
and leaves a ring of coins. Bosses are never elites. Elites are twice as
common outdoors at night.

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
an item slot or a Sun Shard socket) and a **tip** shows what it is, how many
you have and what it does, the same tips as on the HERO screen.

The sword (and the spin attack) also cuts tall grass, bushes and ferns;
now and then a heart or a coin is hiding in them. Pots break at any hit,
from the sword, an arrow or a bomb, and often hold a heart or a coin; they
are back when you return. Walking into the corner of a wall slides the hero
around it.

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
**Waystones**, old standing stones with a carved rune, stand on the town
square of Sunhaven and on the clifftop of Palm Shore: walk up to one to
wake it. The map then marks every waystone you have woken; pick one with the
arrow keys and press Enter (or click it) to travel there at once. There is no
travelling while a boss is fighting you, and no walking out either: while a
boss lives, a red storm seal shuts every way out of its room, and it breaks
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
bounty up on the bounty board in Sunhaven and a green tick once done; a dot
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
catch every kind of fish, find every piece of heart, win in Hero Mode and
more; an earned feat has a gold medal, one not earned yet is dark with a
little bar for how far along you are, and a long bar shows how many you have
earned).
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
A save made in the old world (before the islands) that stopped in a room
which is gone cannot be loaded: start a new game for the Starfall Isles.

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
screen, screen shake, blood, damage numbers, flashing and text speed (`settings.cfg`). The starting buttons are the Input Map in Project Settings
(the OK / DASH row is the action called `jump` there).
Signs and item messages always name your own buttons: in a sign's message,
write `{jump}` (the OK / DASH buttons), `{attack}`, `{shoot}`, `{dash}` or
`{move}` and the game puts in the buttons. A sign can change its words as
the story goes on: select it and fill in **Later If** (an item or a saved
flag, like `lighthouse_lit`) and **Later Message**.

**Talking:** walk up to a villager until a hint appears above their head,
then press the sword button (or left click). Press it again (or Enter, Space,
a click) to show the rest of a line and go on. The world waits while you
read. The speaker's portrait stands beside the words: their mouth moves as
they talk, and they blink now and then. Villagers say new things as the
adventure goes on, so talk to them again after finding something.

The sword has to be found first, and the bow waits in the first temple. A
short walkthrough of what is there so far:

1. **Sunhaven**, the harbor town on Hearth Isle and the hub of the islands.
   Market Row runs along the north street; Hydra's cottage and the old
   storehouse stand at its west end, with a path behind them up to **Hydra's
   farm** (see **Farming** below). Hedda's forge has its yard in the
   north-east, the town square with the waystone, the bounty board and Orla
   the seer lies in the middle, the docks run along the south shore, and the
   **Great Lighthouse** stands out on its rocky point in the south-east. The
   road east leads to Palm Shore. The lighthouse went dark last night: walk
   down to it and talk to **Keeper Tamsin**, who tells how the Storm Corsairs
   smashed the lamp and broke the Sunstone, and gives you the old harbor
   guard's **sword**. From then on three sockets under the sword and bow in
   the HUD wait for the Sun Shards, and the QUESTS page sends you to the
   first one, in the Jungle Temple on Verdant Isle.
   Guard Oswin keeps watch by the east road and has tips on the dash, the
   spin attack and batting shots back; Mira the baker, Farmer Bram (who
   tells how the farm works) and Pip live in town too. Orla the seer stands
   by the square: for 10 coins Orla's crystal ball tells you where the next
   secret or piece of heart you have not found yet is hidden (easiest
   first). The first talk is free, and a hint you paid for is repeated for
   free until you find that thing. The **bounty board** on the square posts
   one hunting job at a time (BEAT 8 SAND CRABS first; the third asks for
   shade panthers, so it is done at night, and the jobs after that ask for
   the creatures of the islands, from snapjaws to corsair gunners); a gold
   "!" over it means a new bounty or a reward is waiting. Only creatures beaten after a bounty
   goes up count; the QUESTS page shows how far along it is, and a message
   tells you when it is done. Walk back to the board for the coins and XP.
   Hedda the smith works at the forge (see **Hedda the smith** above) and
   sells the Golden Edge (50 coins: your sword hits twice as hard, and its
   swing turns gold) and a shield (40 coins: enemy shots that fly at your
   front glance off it, except while you swing the sword). In every shop,
   stand near a thing for sale or point at it with the mouse and a tip shows
   its picture, what it does and its price, and in red how many more coins
   you need when you are short; walk into a thing to buy it.
   Walk into the door of the cottage to enter the **Cozy Cottage**, Hydra's
   home: one chest holds a key, another holds coins. The big **storage
   chest** by the back wall keeps what you do not want to carry: stand by it
   and press the sword button to open it, then choose a row with up and down
   (potions, bombs, scrap and each kind of fish) and press right to store
   one, left to take one back, the sword button to store all of it or
   OK / DASH to take all of it back (never more than your bag holds). What
   lies in it is kept in your saved game. The cottage comes furnished, and
   you can make it your own: stand by the **planning desk** left of the door
   and press the sword button (DECORATE). The furniture you own but have not
   set up waits in the bar at the edge of the screen; choose a piece with Q
   and E (or the mouse wheel), move the frame with the arrows or the mouse,
   and press the sword button (or click) to set it down. A green frame fits,
   a red one says why not: floor pieces stand on free floor, paintings,
   clocks and banners hang on the back wall, rugs lie anywhere on the floor,
   and nothing may stand in the doorway or shut off a corner of the room.
   Press the sword button on a piece to pick it up and move it; the bomb
   button (or the right mouse button) puts it back in the bag. Esc is done,
   and the room is saved with your game. New furniture comes from **Hearth &
   Home** on Market Row (see below). Stand by the bed in the corner and
   press the sword button to sleep: by day you wake after dark, at night you
   wake in the morning, and every heart is full again. Against the back wall
   stands your trophy cabinet: a trophy appears in it for each boss you beat
   (Thornmaw's thorn, King Pincer's claw, Cinderhulk's heart stone, Captain
   Vex's hat and Thalassor's scale) and a golden cup for the Champion's
   Crest. A new trophy twinkles until you walk up to the cabinet, which
   names it with a chime. The locked house next door is the **Old
   Storehouse**: the key that opens it lies in a chest on the clifftop of
   Palm Shore, and inside a heart container, a potion, five bombs and a
   piece of heart wait.
   **Market Row** is lined with the town's shops: the inn, the tavern, the
   **Lucky Star casino**, the general store and **Hearth & Home**, the
   furniture shop. **Tobin's Goods**, the general store, sells a lantern,
   potions, bombs and a shiny lure, and Tobin buys any fish you catch (talk
   to Tobin to sell your bag: while you carry fish, the hint over Tobin's
   head says SELL FISH). Your purse holds up to 99,999 coins. **The Salty Gull**
   is the tavern: a bowl of Greta's fish stew fills every heart for 10 coins
   (walk into the bowl by the bar), and Lyra the bard sings of glowing fish
   in the deep. Marlow deals **High or Low** at a card table there: 5 coins
   a game. A card from 1 to 9 is turned over; say whether the next is higher
   or lower (left or right). Each right guess makes the pot bigger (8, 12,
   20, 30, 50, up to 80 coins); take it with the sword button whenever you
   like, but a wrong guess, or the same card again, loses it.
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
   The **clothes rack** by the weapon rack sells outfits that dye Hydra's
   hair, suit and boots: TIDE TEAL, JUNGLE GREEN, BLOSSOM PINK, EMBER
   ORANGE and NIGHT SHADOW from the start, then CORSAIR RED once Captain
   Vex is beaten, STORM VIOLET once the storm is calmed and CHAMPION GOLD
   (free) for the winner of the Champion's Trial. A row shows each
   outfit's colours and its price; Hydra turns round in the chosen colours
   on the right. Buying one puts it on at once, and an outfit you own goes
   back on for free (STARFALL BLUE is Hydra's own colours). Outfits change
   only the look, never the stats; the one you wear is saved. The outfits
   are listed in `data/items/outfits.json`.
   At **the Rose and Anchor**, Fenwick's inn, a night costs 10 coins:
   stand by a bed and press the sword button, and you wake with every heart
   full and your journey saved.
   Four wooden piers run out from the docks over the shallows to **deep
   water**, too deep to wade; from the end of a pier you can cast into it
   (the fishing box says DEEP SEA; see the fishing rod on Palm Shore below).
   Out there bite fish found nowhere else: sea bass, lanternfish (they feed
   at night) and the giant tuna (it loves the rain); the fish of the sea
   come too, but less often. Catch all three and the legendary **starfin**
   may rise: it fights like a storm and is worth 150 coins. Captain Corwin,
   the harbor master, keeps the docks. Land **eight kinds** of fish (any
   water counts) and Corwin gives you a **sturdy line**: the catch bar drains
   more slowly while a fish is out of the green. Tobin sells a **shiny
   lure** for 40 coins: fish bite sooner, and the rare ones twice as often.
   Both show on the ITEMS and UPGRADES pages of the HERO screen (Tab), and
   the QUESTS page follows Corwin's line and the hunt for the starfin.
   Corwin's boats will wait at the ends of the piers once there is somewhere
   to sail.
2. **Palm Shore**, east of Sunhaven along the road: a grassy clifftop with
   the waystone, a chest with the storehouse key and the stray dog hiding in
   the ferns, then a path down through a gap in the cliff to a sunny beach
   of palms and rock pools and a shallow sea you can wade in. Sand crabs
   scuttle about the beach and storm gulls circle over it: the first fights
   of the game. A chest on the west end of the beach holds a potion, a piece
   of heart lies on a little sandbar out in the shallows, and at night a
   star shard glows on the sand and the shade panther hunts.
   **Maren** the angler fishes from the jetty and gives you a spare
   **fishing rod**. With it you can fish in **any water**: stand at the edge
   of a pond or the sea (or wade in), face the water, and when "FISH" shows
   over your head press the sword button to cast (with the mouse, click the
   water). Maren's fishing post at the end of the jetty works too. The world
   waits while you fish:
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
   sword. Every kind of water has its own fish: ponds (perch, brook trout,
   the mud catfish that feeds at night), the sea (flounder, red crabs, glow
   guppies) and the deep water off the piers of Sunhaven (see above). The
   warm water round Ember Isle is a **lagoon** (goo leeches, glow guppies
   and the rare star squid), and the water round Coral Isle is a **reef**
   (coral snappers, pufferfish, parrotfish and, once the lighthouse shines
   again, the moonray at night; the fish of the sea bite there too, but
   less often). A fish you land goes
   into your **bag**: press **Tab** and pick the FISH page to see it, with a
   box for every kind of fish; its tip tells what it is worth and where it
   bites (a kind never caught shows only where it bites). Below are the
   coins your whole catch would fetch and the fish log. Bring the catch to
   Maren: talking to Maren sells it all. Old boots are tossed back. Every day
   one kind of fish is the **catch of the day** and sells for three times
   its worth: whoever buys fish names it, and its box on the FISH page
   says 3X.
   Catch a minnow, a perch, a silver eel and a glow guppy, and the
   **golden carp** may bite: it pulls hard and is worth 100 coins. Fish
   bite best in the rain: silver eels and glow guppies come more often,
   old boots less, and the golden carp more often too. Silver eels feed at
   night: they bite more than twice as often after dark. Esc puts the rod
   away.

3. **Verdant Isle**, the jungle island. Once Keeper Tamsin has given you
   the sword, a **rowing boat** waits at the far end of the first pier in
   Sunhaven: stand next to it and press the sword button to row across
   (the boat on the island rows you back). A path winds north from the
   little pier through the jungle, over a stream, to the steps of the
   **Jungle Temple**. Snapjaw plants spit seeds (bat them back with the
   sword), burrowing vines pop out of the ground, and **jungle toads**
   crouch with their throats glowing red, then leap at you: step aside, or
   hit one while it crouches. A wall of bushes in the west hides a glade
   with a chest: cut your way in. The waystone by the beach wakes when you
   walk past it.
   Inside the temple: the door on the east side of the hall leads to a room
   where a **push block** has to go onto the socket in the floor; that
   opens the rune gate in front of the chest with the **bow**. Back in the
   hall, shoot both pink **power crystals** in their alcoves: the gate in
   the north wall opens. Behind it, **Thornmaw** waits, a giant snapjaw
   whose roots tunnel under the floor. While it is a mound of earth nothing
   hurts it; near you it bursts out of the ground and stays up for a while:
   strike then. It spits fans of seeds and calls burrowing vines. A storm
   seal shuts the door until it falls. It leaves a heart container and the
   **Jungle Sun Shard**.

4. **Coral Isle**, white sand and a warm reef. Once the Jungle Sun Shard
   is found, a second **rowing boat** waits at the end of the second pier.
   **Old Nerys**, a hermit of the reef, lives by the little pier on the
   north beach and has tips. A lagoon full of coral, **glow jellies** and
   **shellbacks** (go round their shells) runs south to the **Tide
   Temple**, half sunk in the reef: wade out to its door. The rock in the
   west has a cracked wall that a bomb opens (a secret with a chest behind
   it), and stepping stones in the east lead to an islet with another chest.
   Inside the temple: the chest in the west alcove of the hall holds
   **bombs**. Set one down by the cracked wall in the east (step back!).
   Behind it, a channel of deep water splits the deep hall: push the old
   **stone block** up, over the one bridge and into the **rune socket**,
   which opens the gate in the hall's south wall. Another cracked wall there
   hides the **big bomb bag**. Through the gate waits **King Pincer**, a
   giant crowned crab. Sword and arrows clang off its shell (a bomb still
   hurts it). It crouches, shaking, then charges in a straight line: make it
   crash into a wall or one of the four pillars, and while it is dizzy,
   strike. Badly hurt, it charges faster and blows a ring of bubbles each
   time it gets up. It leaves a heart container and the **Tide Sun Shard**.

5. **Ember Isle**, black rock and rivers of lava. Once the Tide Sun Shard
   is found, a third **rowing boat** waits at the end of the third pier.
   **Sooty Pell**, an old prospector, keeps camp by the
   pier and has tips. Lava burns: cross it on bridges, or **dash** over a
   stream one tile wide. **Ember slimes** and **cinder bats** live here. A
   lava lake in the west has islets one tile apart (a chest waits on the
   last one); the cliff in the east has a cracked wall a bomb opens; and a
   wider pool in the south-east hides a piece of heart on an islet two tiles
   out. The **Ember Temple** sits in the volcano's mouth in the south.
   Inside: the temple's old fire burns in the hall, and a moat of lava two
   tiles wide splits it. Shoot an arrow through the old fire and it
   **catches fire**: a burning arrow lights a cold brazier where it lands.
   Light the two braziers on their islets across the moat and the gate to
   the lair opens. In the forge, east, small streams of lava are easy
   dashes; the chest at the end holds the **wind boots**, which make every
   dash longer (over two tiles of lava). A cracked wall in the forge hides
   a piece of heart. Through the gate sleeps **Cinderhulk**, a giant of
   cooling lava. Near it, it wakes: it raises a fist (its shadow shows
   where it lands) and smashes the floor, sending a ring of **fire waves**
   rolling out; hide behind the four pillars or dash through a gap. Now and
   then it leans in and charges. Each third of its health lost sends it
   down on one knee for a moment: strike then. It leaves a heart container
   and the **Ember Sun Shard**.

6. **Blackgale Rock**, the Storm Corsairs' island. Bring the three Sun
   Shards to Keeper Tamsin: the Great Lighthouse shines again, and its beam
   points at the rock. A fourth **rowing boat** then waits at the end of the
   fourth pier. A storm never stops raining on the rock. A stone road runs
   from the jetty north to the gate of **Blackgale Fort**, and **cannons**
   beside it fire across: a cannonball hurts (two hearts), but a sword can
   **bat it back**, and a batted ball flies home and wrecks its cannon (so
   does a bomb). **Corsairs** (cutlass and buckler: strike from behind) and
   **corsair gunners** keep watch, and more camp behind a palisade in the
   west. The cliff in the east has a cracked wall a bomb opens.
   Inside the fort: the **yard**, with cannons by the west wall, and the
   locked **keep gate** in the north: only the **captain's key** fits it.
   The **armory**, east, is a long gallery where cannons along the north
   wall fire down: dodge behind the crates. A chest there holds the
   **hunter's quiver**, another a key that opens the locked **cell** in the
   south-east, where **Bosun Wren** of Captain Corwin's old crew waits
   (talk through the bars). Freed, Wren gives you the **corsair grapple**
   and the **captain's key**. A cracked wall in the north-east hides the corsairs'
   stash. On the roof of the keep waits **Captain Vex**, under the storm.
   Vex **parries** every blow and arrow from the front (a clang and
   sparks), but is slow to turn round: **dash** past and strike from
   behind. Vex raises the cutlass and slashes in a wide arc, or crouches and
   **lunges**; after either, Vex stands open for a moment. A bomb always
   hurts. Each third of Vex's health lost sends Vex down on one knee to
   whistle up two corsairs of the crew. Badly hurt, Vex follows every slash
   with a lunge. Vex leaves a heart container and **Vex's chart**: a red X
   marks the little islet east of Coral Isle, where the corsairs buried
   their hoard. Take your dog there and it digs up 150 coins and the
   **scout's spyglass** (from then on the map marks every place where a
   piece of heart or a secret still hides). The QUESTS page follows the hunt.
   Behind the wreck islet off the north-west shore (grapple over from the
   post on the shore) a **sea gate** leads into the **Smugglers' Grotto**,
   an optional sea cave crossed from mooring post to mooring post. A chest
   on the north rock holds the key to the gate of **the hoard**, where two
   tough (elite) corsairs guard the smugglers' **long chain**: from then on
   the grapple flies twelve tiles, not eight, far enough to reach the
   strongbox on the far islet of the hoard (200 coins, one of the secrets).

7. **The Eye of the Storm.** With Vex beaten, the corsairs flee, but the
   storm in the east still howls. Bosun Wren ties a second boat at the end
   of the Blackgale jetty; it rows into the heart of the storm, to a ring of
   sand and rock round a shallow **whirlpool**. **Thalassor the Tidewyrm**
   sleeps under it and rises when you come near. While its eye is shut its
   scales turn every blow (CLANG!); a bomb still hurts. It opens its eye to
   spit a fan of **water orbs**: strike then, or **bat an orb back** with
   the sword, which always hurts it and leaves it reeling, eye open. It
   raises its head (a shadow grows where it aims) and crashes down on the
   sand, then lies **dazed**, eye open: strike hard. It calls **lightning**
   too: pale rings on the ground show where each bolt will fall, the first
   under your feet, so keep moving. Each third of its health lost sends it
   under the whirlpool, where nothing reaches it, and two storm gulls come.
   Rocks give cover from the orbs; pots hide hearts. In every boss fight the
   camera leans towards the boss, so a big one stays on the screen.

The whole plan is in [docs/STORY.md](docs/STORY.md).

**The end:** when Thalassor falls, the storm breaks: the ending is told in
five pictures (the wyrm sinks into the deep, the lighthouse shines again, a
feast in Sunhaven, Keeper Tamsin names Hydra the first Lightwarden of the
isles, and far away an unknown sail). Then comes the victory screen. It says
how much of the adventure you completed (every quest, secret and piece of
heart counts the same) and shows eight boxes with a picture each: your
hearts, coins and level, the time played, the quests you finished, the
secrets you found, the pieces of heart and the foes you defeated. After
that, CONTINUE on the title screen takes you home to Sunhaven to finish what
is left (quests, secrets, pieces of heart), and the people there talk about
what Hydra did.

**The Champion's Trial:** once the storm is broken, a rowing boat waits on
the south beach of Sunhaven (below the lighthouse). It rows out to the
**Champion's Ring**, an old ring of rock with a shallow pool in the middle
where harbor guards once proved themselves. Strike the great **gong** at its
north end with the sword and the trial begins: the **echoes** of the five
bosses rise in the middle of the ring one after another (Thornmaw, King
Pincer, Cinderhulk, Captain Vex and last Thalassor), each fighting just as
it did the first time, and each title card says which round it is. An echo
leaves no heart container or shard, whatever it called up (vines, crew,
gulls) fades with it, and three hearts fall before the next one rises.
Falling, or rowing away, ends the trial; strike the gong to start again.
Beat all five and you win the **Champion's Crest**: while nothing hurts you,
your hearts slowly mend. A golden cup appears in your trophy cabinet, and
Keeper Tamsin has something to say. Every win after that is worth a purse
of 100 coins.

**Hero Mode:** once an adventure has been won (its save slot shows a star),
NEW GAME asks NORMAL or HERO MODE after you pick a slot. In Hero Mode every
foe has half as much health again (and gives half as much XP again), every
blow costs you twice the hearts, and foes, plants and pots leave hearts half
as often. The slot's line on the title screen says (HERO), and so does the
HERO page of the HERO screen.

**Pieces of heart:** sixteen are hidden. Five are on Hearth Isle: one out on
the lighthouse point in Sunhaven, one in the locked storehouse, one in a
corner of Hydra's farm, one on the sandbar off Palm Shore, and one for sale
in Tobin's store (250 coins, only once). On Verdant Isle one is in a grove
behind bushes and the dog digs another up; on Coral Isle one is on a sandbar
and Old Nerys gives one away once you have caught her the moonray (a reef
fish that bites only at night, after the Great Lighthouse shines again and
once you have caught the coral snapper, the pufferfish and the parrotfish).
One is on a rock in the lava of Ember Isle, one behind a cracked wall in the
Ember Temple's forge, and one at the tip of Gunners' Point on Blackgale
Rock, a sandspit with a corsair cannon that fires straight down it: bat its
shots back with the sword (a ball batted back wrecks the cannon) or let the
shield take them. Four more lie on islets that only the corsair grapple
reaches: one on the island in the pond of Verdant Isle, one on Gull Rock
south of Sunhaven's harbor, one on the white sandbar off the north-east
beach of Coral Isle and one on the wreck islet off the north-west shore of
Blackgale Rock. Orla the seer sells hints, and the dog barks at the pieces
lying about. Each one fills a quarter of an empty heart after your last heart
in the HUD; every fourth gives you one more heart for good.

**The corsair grapple:** Bosun Wren gives it to you in Blackgale Fort. Press
Q or F (gamepad LB) and the hook flies up to eight tiles the way you aim
(towards the crosshair when you use the mouse). On a wooden **mooring post**
it catches and the rope pulls you across to the post, over deep water or
lava; nothing can hurt you on the rope. On a creature it strikes: the
creature is **dazed** for a moment (it stands still with stars over its
head and does not hurt to touch) and is dragged a little closer. Bosses
shrug it off. On coins, hearts or scrap it snags the whole pile and brings
it back to you, even from over the water. On a wall, a rock or a tree it
clinks and comes back. Posts
always stand in pairs, so you can get back. With the **long chain** from the
Smugglers' Grotto the hook flies twelve tiles instead of eight. The grapple
has a slot in the HUD, left of the sword, with its button under it.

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

A path from the north-west corner of Sunhaven, behind the cottage, leads
north to **Hydra's farm**: a big field of grass, a seed stand, a shipping
bin, old willows and a small fresh-water pond (fish bite there too). It is
the calm side of the game: grow crops, sell them and grow more.

1. **Buy seeds** at the seed stand: walk into a packet to buy five seeds
   (turnip 10 coins, carrot 20, pumpkin 40, starmelon 60). The seeds you
   bought last are the ones you plant first.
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
   starmelon grows back and is ready again 2 days later; the others leave
   bare soil to plant again.
4. **Ship your crops.** Walk up to the shipping bin: every crop you carry is
   paid for at once (turnip 4 coins, carrot 7, starmelon 10, pumpkin 16).
   Its tip says how many crops you have shipped in all.
5. **Grow the farm.** The stand also sells **sprinklers**, one at a time
   (100, 140, 180 and 220 coins). Each stands in the field and waters the
   24 patches round it every morning, so you only need to plant and pick
   there.

While you are on the farm, the top right of the screen shows the seeds you
will plant next and how many crops you carry. The field, your seeds, your
crops and the sprinklers are kept in your saved game.

### Where things are in the project

Sunhaven and Palm Shore are built from text maps by a script (see "The
island rooms" in the table): a change made to those two rooms in the Godot
editor is lost the next time the script builds that room again, so change
their room plan in `raw_assets/maps/` instead. The farm and the house
interiors are not built that way: change them in the editor.

| To change | Look in |
|---|---|
| The hero (speed, dash, sword, spin attack, bow) | `src/entities/player/player.tscn`: select the Player node, the values are in the Inspector |
| Combos, the finisher, the dash strike, the perfect dodge, the streak and FURY (how many swings, how hard, how far a creature is thrown, how long the streak waits, how slow the world gets) | the constants at the top of `src/entities/player/hero_combo.gd`. The wall slam: `SLAM_DAMAGE` in `src/entities/enemies/enemy.gd`. The streak in the HUD and its words of praise: `src/ui/hud/combo_meter.gd`. The sparks of a hit and the ring of light: `src/effects/hit_sparks.gd` and `shock_ring.gd`. The sounds (`heavy_swing`, `heavy_hit`, `perfect_dodge`, `fury`) are made by `raw_assets/audio/synth/make_sfx.py` |
| Loot that flies to the hero (from how far, how fast, the hop, the rising chime of coins) | `src/entities/pickups/coin_pickup.gd` (the constants at the top; **Pull Distance** and **Pull Speed** in the Inspector of `coin_pickup.tscn`) and `heart_pickup.gd` |
| The hero's animations | `assets/sprites/player/hero_frames.tres` (double-click it in Godot) and the `hero_*.png` strips next to it |
| The creatures | `src/entities/enemies/`: one scene per creature (`sand_crab.tscn`, `gull.tscn` ...), each using one of the shared scripts there (`crawler.gd`, `diver.gd`, `prowler.gd` ...); select the top node of a scene for its health, speeds and blood colour. The bosses will go in `src/entities/bosses/` (empty for now); their pictures are already in `assets/sprites/bosses/`, drawn by `raw_assets/sprites/make_island_bosses_art.py` |
| The feats (their names, what each asks for) | `data/world/feats.json`; see "The feats page" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#23-the-feats-page). The banner: `src/ui/hud/feat_banner.gd`; the page: `src/ui/menus/feats_page.gd`; the medals: `assets/ui/menus/feat_medal.png`, drawn by `raw_assets/ui/make_feat_art.py` |
| Elite creatures (how often, how much tougher, their reward) | `ELITE_CHANCE`, `ELITE_HEALTH`, `ELITE_XP` and `ELITE_COINS` at the top of `src/entities/enemies/enemy.gd`. A creature that must never be an elite: untick **Can Be Elite** on its scene's top node. The gold outline is `assets/shaders/elite_outline.gdshader`, the sparkles `src/effects/elite_glow.gd` |
| Which boss ends the game, and what the screen says when a boss falls | `FINAL_BOSS` (Thalassor, `thalassor`) and `BOSS_MESSAGES` (by each boss's **Boss Id**) in `src/main/game.gd` |
| The boss health bar | `src/ui/hud/boss_bar.gd`. Any enemy with a **Boss Name** in the Inspector gets the bar while it is in the room |
| The small health bar over a creature (its size, colours, how fast the pale part drains) | the constants at the top of `src/entities/enemies/foe_health_bar.gd` |
| How creatures wind up before an attack (how much they crouch, shake and glow) | `_show_wind_up()` in `src/entities/enemies/enemy.gd`. The ram of the sand crab and the ember slime (how close the hero must be, how long the wind-up, how fast and how long the ram, the rest after it): `src/entities/enemies/foe_lunge.gd`. The gull's: **Lock Time** in the Inspector of `gull.tscn`; the cinder bat's, the shellback's and the corsair's: **Wind Time**; the snapjaw's: **Warn Time** |
| The sprint after a dash and the burst of wind (how much faster, the trail) | the constants at the top of `src/entities/player/hero_sprint.gd` and `src/effects/dash_burst.gd` |
| Arrows in the streak and the power shot (from how many hits, how much harder) | `POWER_STREAK` and `POWER_DAMAGE` in `src/entities/player/hero_combo.gd`; the gold arrow: `src/entities/projectiles/arrow.gd` |
| The title card when a boss fight starts | `src/ui/hud/boss_intro.gd` (how long it stays, its colours). The words under the name are each boss's **Boss Title** in the Inspector |
| Sealing a boss room's exits (the red storm seal, its colour and message) | `src/world/room.gd` (`SEAL_COLOR`, `SEAL_MESSAGE`): every exit of a room with a living boss (a **Boss Name** and a **Boss Id**) gets a seal by itself |
| Energy gates (a glowing door that opens once something has happened) | Select the EnergyGate in its room. See "Energy gates and boss rooms" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#16-energy-gates-and-boss-rooms) |
| What floats over a room (fireflies, spores, dust, embers, sparks, leaves) | Select the room's top node: **Ambience** in the Inspector. The specks themselves: `src/effects/ambience.gd` |
| Birds (how many in a room, how close the hero can come, how long they stay away) | How many: **Birds** on a room's top node. How they behave: the values at the top of `src/effects/birds.gd`. Their pictures: `assets/sprites/effects/birds.png`, drawn by `raw_assets/sprites/make_bird_art.py`; their sounds: `chirp.wav` and `flap.wav` in `assets/audio/sfx/environment/` |
| The shade panther (the night hunter of Palm Shore) | Where it is: ShadePanther in `src/world/overworld/palm_shore_top.tscn` (placed by `raw_assets/maps/palm_shore.py`). How fast it stalks and pounces, how close it keeps: select it for **Stalk Speed**, **Stalk Distance**, **Notice Distance** and **Pounce Speed**; how long it crouches and rests: the values at the top of `src/entities/enemies/prowler.gd`. Health and scrap: `src/entities/enemies/shade_panther.tscn`. The picture: `raw_assets/sprites/make_isle_creatures_art.py`; the growl: `growl.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
| Thornmaw, the Jungle Temple's boss (how fast it tunnels, how long it stays up, its seed fans and vines, its health) | `src/entities/bosses/thornmaw.gd` (the numbers are in the Inspector when you select Thornmaw in `src/entities/bosses/thornmaw.tscn`); where it waits: `src/world/dungeons/jungle_temple_03_lair_top.tscn` |
| King Pincer, the Tide Temple's boss (how fast it walks and charges, how long it winds up and stays dizzy, its ring of bubbles, its health) | `src/entities/bosses/king_pincer.gd` (the numbers are in the Inspector when you select King Pincer in `src/entities/bosses/king_pincer.tscn`); where it waits: `src/world/dungeons/tide_temple_03_lair_top.tscn` |
| Cinderhulk, the Ember Temple's boss (how near the hero must come to wake it, how fast it walks and charges, how long it raises its fist and kneels, how many fire waves each smash sends, how often it charges, its health) | `src/entities/bosses/cinderhulk.gd` (the numbers are in the Inspector when you select Cinderhulk in `src/entities/bosses/cinderhulk.tscn`); where it waits: `src/world/dungeons/ember_temple_03_lair_top.tscn`. Its fire wave: `src/entities/projectiles/ground_wave.tscn`, drawn by `raw_assets/sprites/make_ember_wave_art.py` |
| Captain Vex, Blackgale Fort's boss (how fast Vex circles and lunges, how long Vex raises the cutlass, slashes, crouches, stands open and kneels, what a slash costs, how far Vex keeps from the hero, Vex's health) | `src/entities/bosses/captain_vex.gd` (the numbers are in the Inspector when you select Captain Vex in `src/entities/bosses/captain_vex.tscn`); how long the hero must be behind Vex before Vex turns round: `TURN_TIME` in the script; where Vex waits: `src/world/dungeons/blackgale_fort_03_deck_top.tscn` |
| The cannons (which way they aim, how often they fire, how fast the ball flies, how near the hero must be) | Select the cannon in its room: **Aim**, **Interval**, **Delay**, **Shot Speed** and **Reach**. The script is `src/entities/objects/cannon.gd`; the cannonball (what it costs, how long it flies) is `src/entities/projectiles/cannonball.tscn`. Their pictures are drawn by `raw_assets/sprites/make_fort_art.py` |
| A locked iron gate (what opens it, what it says) | Select the gate in its room (`KeepGate` in the fort's yard, `CellGate` in the armory): **Gate Id**, **Opened By** (an item or flag that opens it instead of a common key; empty: any key), **Locked Message** and **Open Message**. The script is `src/entities/objects/locked_gate.gd` |
| Thalassor, the last boss (how near the hero must come to wake it, how long it guards, spits, aims, lies dazed, reels and stays under; how many orbs and lightning bolts, and how many once badly hurt; how far and fast its head strikes, what the strike costs, its health) | `src/entities/bosses/thalassor.gd` (the numbers are in the Inspector when you select Thalassor in `src/entities/bosses/thalassor.tscn`); the order of its attacks: `ATTACKS` in the script; where it sleeps: `src/world/overworld/eye_of_the_storm_top.tscn` (placed by `raw_assets/maps/eye_of_the_storm.py`) |
| Thalassor's lightning (how long the warning ring shows, how wide a bolt hurts, what it costs) | `WARN_TIME`, `RADIUS` and `damage` in `src/entities/projectiles/storm_bolt.gd` |
| The Champion's Trial (which echoes rise and in what order, how long between rounds, how many hearts fall, the coins for winning again, the music) | `ECHOES`, `FIGHT_MUSIC` and `LAST_MUSIC` at the top of `src/entities/objects/champion_gong.gd`; the rest in the Inspector when you select the Gong in `src/world/overworld/champions_ring_top.tscn` (built by `raw_assets/maps/champions_ring.py`). An echo is the boss scene itself with its **Boss Id** emptied, so a boss changed in its own scene changes in the trial too |
| How far the camera leans towards a boss in a fight | `BOSS_LEAN`, `BOSS_LEAN_MAX` and `BOSS_LEAN_REACH` at the top of `src/entities/player/player.gd` |
| Where it storms | Select the room's top node: **Stormy** (it rains there always until the story breaks the storm). Blackgale Rock, the roof of the keep and the Eye of the Storm storm |
| Lava (where it burns, how much) | Lava is a tile in the island tile sheet (`L` in the room plans in `raw_assets/maps/`); every tile marked as a hazard burns the hero for one heart and knocks them back the way they came (`_check_hazards` in `src/entities/player/player.gd`). A dash, or the moment of safety after a hit, carries the hero over it unhurt |
| The jungle toad (how far and how high it leaps, how long it crouches) | `src/entities/enemies/hopper.gd`, used by `src/entities/enemies/jungle_toad.tscn` |
| The Sun Shard a temple boss leaves behind | `src/entities/pickups/sun_shard.tscn`; which shard each boss leaves: its **Shard Id** in the Inspector |
| The rowing boats between the islands (where they go, when they wait) | Select the boat in its room (`BoatVerdant`, `BoatCoral`, `BoatEmber` and `BoatFort` at the ends of the four piers in `src/world/overworld/sunhaven_top.tscn`, `BoatRing` on the south beach of Sunhaven, `BoatHome` on each island, `BoatStorm` at the end of the Blackgale jetty): **Target Room**, **Target Entry** and **Shown If**. The script is `src/entities/objects/row_boat.gd` |
| The dog (where the stray hides, how it follows, what it smells, what lies buried) | The stray: StrayDog in `src/world/overworld/palm_shore_top.tscn`; its words: `src/entities/npcs/stray_dog.tscn`. How fast it runs, how far it smells and how long it barks and digs: the values at the top of `src/entities/npcs/dog.gd`. The buried things: the DigSpot nodes in Sunhaven and on Palm Shore (`src/entities/objects/dig_spot.tscn`): select one for its **Pickup Id** (one of `SPOTS` in `src/entities/objects/dig_spot.gd`), **Item Id** and **Amount**. The quest: `dog` in `data/world/journal.json`. The pictures: `raw_assets/sprites/make_dog_art.py` (portrait: `raw_assets/ui/make_portraits.py`); the bark, whimper and digging: `bark.wav`, `whine.wav` and `dig.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
| Hedda the smith, scrap and the mail (the prices, how many plates, how fast they mend, which foes leave scrap) | Hedda: HeddaSmith in `src/world/overworld/sunhaven_top.tscn`; what Hedda says: `data/dialogue/hedda.json`. The forge: Forge in the same room (`src/entities/objects/forge.tscn`; its glow, light and anvil: the values at the top of `forge.gd`). The prices: IronMail, StarmetalMail, StarmetalEdge and ScrapTrade (the coins Hedda gives for scrap: **Amount**) in the same room, **Price** and **Scrap Price** (when one appears: **Shown If** and **Also Shown If**); they are set in `_forge()` of `raw_assets/maps/sunhaven.py`. How hard the Starmetal Edge hits: `_damage_factor()` in `src/entities/player/player.gd`; its violet swing: `_gild()` in the same script. How many plates and how fast they mend: `IRON_PLATES`, `STARMETAL_PLATES` and `MEND_TIME` in `src/core/armor.gd`. Which foes leave scrap: select the enemy's top node in its scene, **Scrap Chance** in the Inspector (an elite leaves `ELITE_SCRAP`, in `src/entities/enemies/enemy.gd`). The quest: `smith` in `data/world/journal.json`. The pictures: `raw_assets/sprites/make_smithy_art.py` (Hedda: `make_villagers.py`; portrait: `raw_assets/ui/make_portraits.py`); the anvil, the clang, the scrap and the mending: `anvil.wav`, `armor_clang.wav`, `scrap_pickup.wav` and `plate_mend.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
| Sleeping in the cottage bed (the hours you wake at) | Select the Bed in `src/world/interiors/house_01_cottage_top.tscn`: **Night Hour** and **Morning Hour**. How long the screen stays dark, and the message: `src/entities/objects/bed.gd` |
| The farm (what grows, how many days each crop needs, what it sells for, which grow back) | `data/items/crops.json` (its `about` line explains every value). Seed and sprinkler prices: the ShopItems in `src/world/overworld/farm_top.tscn` (TurnipSeeds ... Sprinkler4). Where the field is: **Area** on the FarmField node of that room; where the sprinklers stand and how far they reach: `SPRINKLERS` and `SPRINKLER_REACH` in `src/core/farm.gd`. The prompt, frame and box at the top right: `src/entities/objects/farm_field.gd`; the shipping bin: `src/entities/objects/shipping_bin.gd`. The pictures: `raw_assets/sprites/make_farm_art.py` |
| The storage chest in the cottage (what it keeps, how many) | `GOODS` and `MAX_STORED` in `src/core/home.gd` (fish are kept by their ids from `data/items/fish.json`); the screen: `src/ui/home/storage_screen.gd` (`ROWS`, where things sit); where it stands: StorageChest in `src/world/interiors/house_01_cottage_top.tscn`; its picture: `raw_assets/sprites/make_home_art.py` |
| The trophy cabinet (what earns each trophy, what it is called, where it stands) | `EARNED_BY` (a boss's id or an item id), `NAMES` and `SPOTS` at the top of `src/entities/objects/trophy_shelf.gd`; where the cabinet stands: TrophyShelf in `src/world/interiors/house_01_cottage_top.tscn`; the pictures: `raw_assets/sprites/make_trophy_art.py` (move its `SLOTS` and the script's `SPOTS` together). The trophy pictures are still those of the old world's bosses and are to be redrawn for the new ones |
| Vesper and the fallen stars (the shards, the Moon Pendant) | Vesper: VesperStargazer in `src/world/overworld/sunhaven_top.tscn` (**Night Only**, and the gift settings); what Vesper says: `data/dialogue/vesper.json`; the quest on the QUESTS page: `stars` in `data/world/journal.json`. The shards: the StarShard nodes in Sunhaven, on the farm and on Palm Shore (`src/entities/pickups/star_shard.tscn`, each with its own **Pickup Id**); their message and glow: `src/entities/pickups/star_shard.gd`. How much harder the pendant strikes: `moon_bonus` in `src/core/day_night.gd`. The sun or moon on the HUD: `src/ui/hud/day_clock.gd` |
| Day and night (how long a day is, when dusk and dawn come, how dark the night is) | How long and when: `DAY_LENGTH`, `START_HOUR`, `DUSK` and `DAWN` in `src/core/day_night.gd`. How it looks (how dark, its colours, how far the hero sees, the fireflies): the values at the top of `src/effects/night.gd`. The lamps by the house doors: `light_radius` in `src/entities/objects/house.gd`. The night tune: `NIGHT_MUSIC` and `NIGHT_MUSIC_FADE` in `src/effects/night.gd` (the tune is `night_theme` in `raw_assets/audio/synth/make_music.py`). The crickets and the owl: how loud and how often at the top of `src/effects/night.gd`; the sounds are `crickets.wav` and `owl.wav` in `assets/audio/sfx/environment/`, made by `raw_assets/audio/synth/make_sfx.py`. Where it gets dark: tick **Outdoors** on a room's top node. Elites at night: `ELITE_NIGHT_CHANCE` in `src/entities/enemies/enemy.gd`; fish at night: `night` and `night_chance` in `data/items/fish.json` |
| Rain showers (how often, how long, how heavy, the lightning) | How often and how long: `CHECK_TIME`, `RAIN_CHANCE` and `RAIN_TIME` in `src/core/weather.gd`. The rain itself (how many streaks, how dark the sky gets, how often lightning strikes, how loud it is): the values at the top of `src/effects/rain.gd`. Where it rains: tick **Outdoors** on a room's top node |
| Rooms (tiles, enemies, chests, exits) | `src/world/`; see "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| The island rooms (their maps, and who and what stands where) | the room plans in `raw_assets/maps/` (one `.py` file per room: `sunhaven.py`, `palm_shore.py`, `verdant_isle.py`, `jungle_temple_01_hall.py`, `coral_isle.py`, `tide_temple_01_hall.py` ...); then run `python3 raw_assets/maps/build_rooms.py <room>` (or without a room name for all of them), which writes the room scene again. The letters of the maps are explained at the top of `build_rooms.py`; the tiles they stand for are named in `raw_assets/maps/island_tiles.json`. The tiles themselves: `raw_assets/sprites/make_island_tiles.py` (section 11 of `docs/ASSET_GUIDE.md`) |
| How the outdoor ground is shaded (the wavy borders between grounds, the wall faces, the shadows, the little details over plain ground) | What each tile is: **terrain** and **raised** in the Custom Data of `assets/tilesets/overworld/islands_top.tres` (the farm still uses the older `overworld_top.tres`); which ground runs onto which and how often a detail shows: the metadata of that tile set and `src/world/tile_shading.gd`; the pictures: `islands_edges.png`, drawn by `raw_assets/sprites/make_island_tiles.py`. See the tile sheets in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md) |
| The shadows things cast on the ground, the cloud shadows, see-through palms and houses | They come by themselves in every room. How dark, how long and where they point through the day: the constants at the top of `src/effects/sun_shadows.gd` (`DAY_STRENGTH`, `LONG`, `SHORT`, `MORNING_ANGLE`, `EVENING_ANGLE` ...). One thing's own shadow: select its top node and use the group `no_shadow` or the Metadata `shadow_height` / `shadow_lift` (see "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built)). Clouds (how dark, how fast): `src/effects/cloud_shadows.gd`; their picture: `raw_assets/sprites/make_cloud_shadow_art.py`. How tall a thing must be to turn see-through and how see-through it gets: `MIN_HEIGHT` and `FADED` in `src/effects/see_through.gd`. How high a thrown creature flies: `THROW_HEIGHT` in `src/entities/enemies/enemy.gd` |
| House interiors | `src/world/interiors/`. A house's door: select the house in Sunhaven and set Interior Room, Locked and Door Id in the Inspector (for Sunhaven, set them in `_buildings()` of `raw_assets/maps/sunhaven.py`) |
| What a chest holds | Select the chest in its room: Item Id (`sword`, `bow`, `coins`, `key`, `potion`, `bombs`, `heart_container`, `heart_piece`, `sword_upgrade`, `bow_upgrade`, `shield`, `lucky_charm`, `wind_boots`, `lantern`, `quiver`, `bomb_bag`, `fishing_rod`, `golden_hook`, `mail`, `scout_eye`, and the Sun Shards `shard_jungle`, `shard_tide` and `shard_ember`) and Amount |
| A quest for beating every enemy in a room | Select the room's top node: **Clear Flag** and **Clear Message**. See "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| The burrowing vine (how fast it tunnels, how long it stays up) | `src/entities/enemies/burrowing_vine.tscn` (its script is `burrower.gd`): the values are in the Inspector |
| Palms and trees | `src/entities/objects/forest_tree.tscn`; select a tree in its room for its **Picture** (`island_palm.png`, `island_palm_2.png` or `jungle_tree.png` in `assets/sprites/objects/`; the scene on its own shows `forest_oak.png`) |
| Pieces of heart | `src/entities/pickups/heart_piece.tscn`; drag it into a room's `Actors` and give it a **Pickup Id** no other pickup uses (a villager's gift, a shop item or a buried thing can be a piece of heart too; see "Pieces of heart" in docs/ASSET_GUIDE.md). List every piece in `heart_pieces` in `data/world/journal.json` and keep their number a multiple of four. How many make a heart: `PIECES_PER_HEART` in `src/autoload/game_state.gd` |
| Bombs (fuse, blast size, damage) | `src/entities/projectiles/bomb.tscn`: select the Bomb node, the values are in the Inspector |
| Push-block puzzles (stones, sockets) | `src/entities/objects/push_block.tscn` and `block_socket.tscn`. See "Push-block puzzles" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#17-push-block-puzzles) |
| Pots | `src/entities/objects/pot.tscn`. Select a Pot in its room to change its Picture, shard colour and the chances of a heart or a coin. Every heart and coin that enemies, plants and pots leave behind comes from `src/core/loot.gd` |
| Cracked walls (secrets) | Select the CrackedWall in its room: Wall Id and Picture. See "Bombs and cracked walls" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#15-bombs-and-cracked-walls) |
| Shop prices | Select the ShopItem in its room (Tobin's store, Hedda's forge in Sunhaven ...): Item Id, Amount and Price. Its tip takes the item's name and words from `data/world/items.json`; **Tip Name** and **Tip Text** in the Inspector replace them (the fish stew in the tavern uses them). How near the hero must stand for a tip: `NEAR` in `src/ui/hud/world_tip.gd` |
| The HUD's tips (what pointing the mouse at the hearts, counters, bars and slots says) | `src/ui/hud/hud_tips.gd` (the words: the constants at the top; the items' names and words come from `data/world/items.json`); the tip box itself: `src/ui/hud/world_tip.gd` and `src/ui/menus/info_tip.gd` |
| Items and their messages | `src/core/items.gd` |
| The lucky charm (how much more often hearts drop) | `CHARM_FACTOR` and `CHARM_MAX_CHANCE` in `src/core/loot.gd` |
| The wind boots (how much faster, how much sooner the dash is ready, how much further it goes) | `WIND_BOOTS_SPEED`, `WIND_BOOTS_DASH_COOLDOWN` and `WIND_BOOTS_DASH_REACH` in `src/core/items.gd` |
| Dark rooms (how dark, how far the hero sees with and without the lantern) | Tick **Dark** on a room's top node. How dark: **Strength** in `src/effects/darkness.gd`; how far the hero sees: `HERO_RADIUS` and `LANTERN_RADIUS` there |
| Fishing (the fish, what each is worth, in which waters it bites, how often, how hard it pulls) | `data/items/fish.json` (its `about` line explains every value). Which water a room has: **Water Kind** on the room's top node (fresh, sea, lagoon, deep or reef). How long a bite takes, the perfect hook, the balance bar (how fast the green moves, how fast the catch bar fills and drains), the runs (how often, how many presses) and what the golden hook and sturdy line change: the constants at the top of `src/ui/fishing/fishing_game.gd` (a fish's `speed` in `fish.json` makes it swim faster, give less time to hook it and need more presses in a run; its `zone` sets the size of the green part). Casting by any water (how far the line reaches, how near a creature may be): the constants at the top of `src/entities/objects/fishing_line.gd`. A fishing spot: `src/entities/objects/fishing_spot.tscn` (its Talk lines are shown while the hero has no rod). The bag: `src/core/fish_bag.gd` (how many of one kind it holds, what the waters are called) and the FISH page of the HERO screen, `src/ui/menus/fish_page.gd`. Who buys fish: tick **Buys Catch** on a villager |
| The card game in the Salty Gull (what a game costs, the pots, the cards) | `STAKE`, `POTS`, `LOWEST` and `HIGHEST` at the top of `src/ui/cards/card_game.gd`; Marlow's rules: Talk on MarlowDealer in `src/world/interiors/house_04_tavern_top.tscn` (the scene is `src/entities/npcs/card_dealer.tscn`) |
| The casino's slot machines (what a pull costs, the reels, what three of a kind pays) | `BET`, `STRIP` (the symbols on each reel, in order) and `PAYS` (one number per symbol: cherry, bell, coin, clover, star, crystal) at the top of `src/ui/cards/slot_game.gd`; the gold machines: Stakes on GoldSlot1-3 in `src/world/interiors/house_07_casino_top.tscn` |
| The colours of the art (one bright shared palette of 84 colours) | `raw_assets/palette/starfall_palette.gpl` (open it in your paint program, or edit a colour's line); after drawing or changing a picture run `python3 raw_assets/palette/apply_palette.py <its folder>`, which moves it onto the palette and calms the tile textures (section 11 of `docs/ASSET_GUIDE.md`) |
| The furniture (names, prices, sizes, which ones are solid, what the cottage starts with) | `data/world/furniture.json`: one entry per piece in `pieces` (`kind` is floor, rug or wall; `size` in tiles; `region` its place in `assets/sprites/objects/furniture.png`), and `starter`, where each piece of the first furniture stands (column, row); redraw the pictures with `raw_assets/sprites/make_furniture_art.py` |
| Where furniture may go in the cottage | HomeDecor in `src/world/interiors/house_01_cottage_top.tscn`: `area` (the floor tiles, column, row, width, height), `wall_tile` (the plain wall panel paintings hang on) and `reserved` (wall tiles kept bare); the planning desk: PlanDesk in the same scene; the rules and the red messages: `src/entities/objects/home_decor.gd` |
| The casino's blackjack (what a hand costs, when the dealer stops) | `BET` and `DEALER_STANDS` at the top of `src/ui/cards/blackjack_game.gd`; the purple High or Low table's stakes: Stakes on HighLowTable in `src/world/interiors/house_07_casino_top.tscn` |
| Archery ranges (the clock, the prize) | `src/entities/objects/archery_range.tscn` and `archery_target.tscn` (no room has one yet); a range's **Range Id**, **Time Limit** and **Reward Item** are in the Inspector. See "Archery ranges" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| Braziers (how far their light reaches) | `src/entities/objects/brazier.tscn`; select a Brazier in its room for its **Brazier Id**, or tick **Always Lit** for a fire that never goes out (an arrow shot through a lit brazier catches fire and lights a cold one where it lands: `src/entities/projectiles/arrow.gd`). See "Dark rooms and braziers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| Batting shots back (how much faster, how long and how hard a batted shot flies) | `BATTED_SPEEDUP`, `BATTED_LIFETIME` and `BATTED_DAMAGE` in `src/entities/projectiles/enemy_shot.gd`. A kind of shot that cannot be batted: untick **Can Bat Back** on its scene's top node (as on `src/entities/projectiles/ground_wave.tscn`); the golden shot: `raw_assets/sprites/make_batted_orb_art.py`; the ting: `orb_deflect.wav`, made by `raw_assets/audio/synth/make_sfx.py` |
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
| The bounty board's jobs (which creatures, how many, the coins and XP) | `data/world/bounties.json`, one bounty after another; the board is `src/entities/objects/bounty_board.tscn` (on the town square of Sunhaven), the rules `src/core/bounties.gd` |
| Villagers and what they say | Select the villager in its room: Speaker Name, Picture, Talk, and Later If / Later Talk and Last If / Last Talk for what they say further on. A villager with a lot to say over the story (Keeper Tamsin, Captain Corwin, Hedda, Vesper, Orla the seer, Old Nerys) uses a **Dialogue File** instead: `data/dialogue/keeper_tamsin.json`, `corwin.json`, `hedda.json`, `vesper.json`, `orla_seer.json` and `old_nerys.json`, each a list of stages from the start of the story to its end. The people of Sunhaven and Palm Shore are placed, with their words, in `_people()` of `raw_assets/maps/sunhaven.py` and `palm_shore.py`. The scene is `src/entities/npcs/villager.tscn`; see "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The three Sun Shards (their names, messages and icons, the sockets in the HUD) | their messages and icons: `src/core/items.gd`; the sockets under the sword and bow: `src/ui/hud/hud_bar.gd`; their names and where-to-look hints on the ITEMS page: `data/world/items.json`; the pictures: `raw_assets/sprites/make_sun_shard_art.py`. Which temple holds which shard: [docs/STORY.md](docs/STORY.md) |
| Orla the seer's hints and price | The hints are the `hints` list in `data/world/journal.json` (easiest first, one per secret and piece of heart; each one's `where` is also the place the scout's spyglass marks on the map). Orla's price and lines: select OrlaSeer in Sunhaven (**Price**, **First Talk**, **Poor Talk**, **Done Talk**; what Orla says before each paid hint follows the story, from `data/dialogue/orla_seer.json`, the **Dialogue File**); the scene is `src/entities/npcs/fortune_teller.tscn`. See "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The dialogue box | `src/ui/dialogue/` (how fast the mouth moves and how often the portraits blink: the constants at the top of `dialogue_box.gd`) |
| The villagers' portraits | `assets/ui/portraits/`, drawn by `raw_assets/ui/make_portraits.py`; a portrait has the file name of the villager's picture. See "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The map in the pause menu (where each place sits, the ways between them) | `data/world/world_map.json`; see "How a room is built" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| A room that changes later (for example once the storm is broken) | a RoomChange node in the room (the script `src/world/room_change.gd`; no room has one yet): **After**, **Tile Swaps**, **New Name**, **New Background Color**, **New Ambience**, **New Music** and **Removes**. See "A room that changes later" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#12-how-a-room-is-built) |
| The scout's spyglass (the map marks hidden things) | it is buried in the corsairs' hoard on Coral Isle (the HoardSpot in `src/world/overworld/coral_isle_top.tscn`, which waits for `vex_chart`); Vex's chart, its picture and message: `src/entities/bosses/captain_vex.gd` (the picture is drawn by `raw_assets/sprites/make_chart_art.py`); its message and icon: `src/core/items.gd` (the icon is drawn by `raw_assets/ui/make_scout_eye_icon.py`); the sparkles it puts on the map: `src/ui/menus/world_map.gd` |
| Waystones (fast travel from the map) | `src/entities/objects/waystone.tscn`; see "Waystones" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#19-waystones) |
| The creature book (names, tips, which picture is shown) | `data/world/bestiary.json`; see "The creature book" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#20-the-creature-book) |
| The quests in the pause menu, and which secrets and pieces of heart are counted | `data/world/journal.json`; see "The quest journal" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#18-the-quest-journal) |
| Lost things for side quests | `src/entities/pickups/quest_item.tscn`: Item Flag, Picture, Message. See "Villagers" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#14-villagers) |
| The letters of all text (the font, its outline and shading, the big title letters) | `assets/fonts/pixel_font_5x7.png`, drawn by `raw_assets/ui/make_font.py`; how it is drawn: `src/ui/pixel_text.gd`. See "The font" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md). Big letters on a text node: tick **Big** in the Inspector |
| Title screen, HUD, pause menu, Controls menu, map, QUESTS page, victory screen | `src/main/main.tscn`, `src/ui/hud/`, `src/ui/menus/` |
| The HERO screen (Tab): its tabs, the tip, the bar of keys, and its seven pages | `src/ui/menus/hero_screen.tscn` and `hero_screen.gd` (tabs, keys, moving the focus), `info_tip.gd` (the tip), `screen_page.gd` (what every page shares), `hero_page.gd`, `items_page.gd`, `upgrades_page.gd`, `quests_page.gd`, `fish_page.gd`, `creatures_page.gd`, `feats_page.gd`. The names, words and where-to-look hints of the items, and the UPGRADES cards: `data/world/items.json`. The pictures of the tabs and the pause menu: `raw_assets/ui/make_ui_icons.py` |
| The opening story (its pictures and text) | `data/dialogue/story_intro.json`; the pictures are drawn by `raw_assets/ui/make_isle_story_art.py`; see "The opening story" in [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#21-the-opening-story) |
| The ending pages after the final boss (their pictures and text) | `data/dialogue/story_ending.json`, shown by `src/ui/menus/story_ending.tscn`; see the same section |

The art is a mix of pieces from your two sprite sheets (the hero, posed into
animation frames from your updated sheet and your Hydra sketch, and a few
objects such as the chest and the willow tree) and pictures drawn for the
game by the scripts in `raw_assets/` in the bright palette of the Starfall
Isles (the island tiles, the creatures, the bosses, the villagers and the
buildings). Replace any picture by saving a new one over it with the same
name and size; [docs/ASSET_GUIDE.md](docs/ASSET_GUIDE.md#11-the-art-of-the-base-game)
lists them.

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
| Godot engine (import, load every file, run, export) | The real Godot 4.7.2 imports the project, loads every file, starts the game, tests an export, and runs the game tests (it plays the game and checks walking, dashing, chests, sword, bow, exits, hazards, the shops, fishing, the farm, day and night, the creatures and game over) |

The Godot check also takes pictures of the title screen, the rooms and the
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
| The hero | The blue-haired armoured hero from your updated sheet and your Hydra sketch, animated from the front, the back and the side (stand, walk, sword, bow, and a fall when the hero is beaten): a white armoured suit, a dark shoulder plate, chest vents, arm diamonds, dark gloves and bracers, steel-blue gold-banded boots, a face you can see with cheek marks, and a steel sword with a blue gem. Smooth 8-frame walks and a 4-frame swing | Change the colours or poses in `raw_assets/sprites/make_hero.py` and run it again, or redraw the frames in `assets/sprites/player/hero_*.png`, see [ASSET_GUIDE.md](docs/ASSET_GUIDE.md#11-the-art-of-the-base-game) |
| Strict script typing | A script without types does not run | `project.godot`, see [BUILD_SAFETY.md](docs/BUILD_SAFETY.md#strict-script-typing) |
| Area folders | `overworld`, `dungeons`, `interiors`, `caves` (for now only `overworld` and `interiors` hold rooms); every room is seen from above and its name ends in `_top` | `tools/project_layout.json`, see "Renaming or removing a folder" in [PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md) |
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
