# The story

A plan for the whole game, from the first screen to the last. The game you
can play today is the playtest: most of its places, people and bosses are
already here, and the story below ties them together, with a few new pieces
to build. The list at the end says what to build, in order, and which steps
are in the game already.

Keep it simple: every chapter has one goal, one place, one thing to find
and one boss. Side quests stay optional.

## In one paragraph

A green star falls on the kingdom one night. It is an alien ship, and by
morning the fields have turned purple and strange creatures walk the land.
The knights rode out to the crash and never came back. Only one young squire
is left in Meadow Village: **Hydra**, the hero. Elder Wren remembers an old story. Long
ago the first kings beat an invader like this one with three **Kingstones**,
and they hid the stones around the kingdom. The hero finds the old knight's
sword and a bow, breaks into the aliens' lair, and learns where the knights
went. Then the hero finds the three Kingstones, walks through the portal into
the mothership, frees the captured knights, and destroys the **Overmind**,
the great alien mind behind the invasion. The ship falls into the sea, the
fields turn green again, and Hydra is knighted.

## The world

| Place | What it is in the story |
|---|---|
| Meadow Village | The hero's home and the hub: people, the well, and Market Row, its west street with Tobin's store, the Salty Gull tavern, the Rose and Anchor inn (rest and save), the Lucky Star casino and Hearth & Home, the furniture shop |
| Meadow Harbor | West of Market Row, by the sea: the docks out to the deep water and Captain Corwin |
| Lighthouse Isle | An island off the harbor, reached by rowing boat: a reef full of fish and a lighthouse whose lamp went cold when aliens nested in its tower (side quest) |
| Corrupted Fields | The first purple land; the road east is blocked by pink crystals |
| Crystal Cave | The bow lies deep inside |
| Alien Lair | The aliens' first nest on the ground; the Horned Brute guards it |
| Sunny Shore, Sea Grotto, Gull Cliffs | Where the green star crashed; Old Nell and Maren live here |
| Whispering Woods, the Hollow | Burrowers dig everywhere; the Burrower Queen nests in the Hollow |
| Old Mine | Doran's mine, behind the queen's seal; the **Earth Kingstone** lies at its far end |
| Old Well, Hopper Den | Under the village; the Great Hopper has swallowed the **Sea Kingstone** |
| Forgotten Shrine, Sunken Crypt | The old kings' shrine; the **Sun Kingstone** lies in the crypt's tomb |
| Proving Ring | The knights' old arena: a trial for a prize |
| Alien Mothership, Hatchery, Core | Through the portal, high above the kingdom; the Overmind waits in the core |

## The people

| Who | Role |
|---|---|
| Hydra, the hero | The last squire of Meadow Village. Silver armour, blue hair. Says nothing. The villagers call them by name |
| Elder Wren | Keeps the old stories. Sends the hero out and explains the Kingstones |
| Guard Oswin | The only guard left. Warns about the road east, cheers the hero on |
| Farmer Bram and Bessie | Bram's goat ran into the fields (side quest) |
| Mira the baker | Feeds the hero; her husband was one of the knights who never came back |
| Pip | A child who saw the green star fall. Always first with news |
| Old Nell | Lost her lucky shell in the cliff (side quest) |
| Maren the angler | Fishing, and the golden carp (side quest) |
| Rowan the hunter | Fights the burrowers in the woods; the archery range |
| Doran the miner | Knows the mine; tells the hero where the Earth Kingstone lies |
| Vesper the stargazer | Out only at night, watching the sky. Three real stars fell; bring their shards for the Moon Pendant (side quest) |
| The stray dog | Ran into the woods, scared off by the aliens. Once petted it follows the hero, barks at hidden things and digs up buried ones (side quest) |
| Hedda the smith | Forges mail, and later tempers the Golden Edge into the Starmetal Edge, from the scrap of beaten aliens: the aliens' own metal turned against them (side quest) |
| Orla the seer | Sells hints. Reads the stars: she knows the Overmind is the head of the swarm |
| The folk of Market Row and the harbor | Tobin the shopkeeper (buys any fish), Greta the barkeep (fish stew), Fenwick the innkeeper (beds that save), Lyra the bard (songs and rumours), Marlow the card dealer (High or Low), Viola, who runs the Lucky Star casino (slot machines), Silas, its blackjack dealer, Juniper the carpenter of Hearth & Home (furniture for the cottage), and Captain Corwin, the harbor master (his sturdy line for eight kinds of fish, and the tale of the starfin) |
| Keeper Tamsin | The old keeper of the lighthouse on Lighthouse Isle. Asks the hero to light its great lamp again, gives the golden hook and tells of the moonray (side quest) |
| Captain Aldric (new) | Leader of the lost knights. Found in the crypt, taken over by an alien parasite |
| The Overmind | The great alien mind. It turns living lands into nests, and its creatures are its hands |

## The story, chapter by chapter

Status: **ready** means it is in the game now and only its words change,
**change** means it is in the game but works a little differently, **new**
means it has to be built.

### Prologue: the green star

- The opening pages: the peaceful kingdom, the falling star, the purple
  fields, the knights who never came back. **ready**
- The hero wakes in Meadow Village. Elder Wren says an old blade rests in the
  stone ruins to the north. **ready**

### Act 1: the road east

**Chapter 1: the blade in the ruins.** The hero takes the sword from the
ruins. Villagers teach the basics (a sign for each button). **ready**

**Chapter 2: the purple fields.** Pink crystals block the road east. The bow
lies deep in the Crystal Cave north of the fields. Shoot both crystals.
**ready**

**Chapter 3: the Brute's lair.** The Horned Brute guards the Alien Lair. Boss 1.
After it falls, the hero finds Captain Aldric's broken shield and learns
that the aliens carry people up through a portal. The portal tears open, but
it burns with alien light: anyone who walks in is taken over by the
Overmind. **done**: the portal opens but burns red and throws the hero back.

Back in the village, Elder Wren tells the old story: the first kings beat
an invader like this with three Kingstones. Carried together, they shield
their bearer's mind, and they break the Overmind's shield. The main quest
now lists the three stones. They can be found in any order. **done**: the
elder's words (`data/dialogue/elder_wren.json`) and the journal steps.

### Act 2: the three Kingstones

**The Earth Kingstone (woods, Hollow, mine).** Burrowers dig under the
Whispering Woods. Their queen nests in the Hollow to the north: the
Burrower Queen, boss 2. Her seal breaks and opens the tunnel to the Old
Mine. Doran says the old kings hid something at the bottom of his mine. The
stone lies at the far end. **done**: the Earth Kingstone floats at the far
end of the mine.

**The Sea Kingstone (the Old Well).** Pip hears croaking from the village
well. Under it, behind a cracked wall (bombs from the shop), the Great
Hopper has swallowed the Sea Kingstone. Boss 3. It drops the stone when it
falls. **done**: the Sea Kingstone appears in the den when the Hopper falls.

**The Sun Kingstone (shrine and crypt).** The Forgotten Shrine's old seal
needs the push-block puzzle. Stairs lead down into the Sunken Crypt, pitch
dark (lantern from the shop). Light the four braziers and the crypt fills
with light. In its middle waits Captain Aldric, taken over by an alien
parasite: the **Crypt Warden**, boss 4. Beaten, the parasite dies and Aldric
wakes. He gives the hero the Sun Kingstone he was guarding, tells the hero
that the other knights are held on the mothership, and walks home to Mira's
bakery. **done**: a knight kneels asleep in the middle of the crypt and
stirs as each brazier is lit; with all four it rises as the Crypt Warden.
Aldric gives the Sun Kingstone and is then in the village, next to Mira's
bakery.

With all three stones, the portal's light turns gold: the hero can go
through. **done**: the portal waits for the three stones.

### Act 3: the mothership

**Chapter 1: the great hall.** The portal leads into the mothership. An energy
gate bars the way north; break the two power crystals that feed it. **ready**

**Chapter 2: the captured knights.** Along the way, five knights hang
asleep in alien pods. Break a pod to free a knight; each one gives something
(a potion, arrows, a heart) and stands guard by the portal. **done**: five
pods around the ship (one behind the cracked bricks in the north-west, one
past the gate); three hits break one, and Sir Cedric, Dame Isolde, Sir
Gareth, Dame Brenna and Sir Osric give a potion, bombs, coins, a potion and
a heart container. Arrows never run out, so bombs and coins stand in for
them.

**Chapter 3: the core.** The Overmind waits in the core. Boss 5, the last.
The Kingstones crack its shield for good, so the fight is about its eye and
its wisps. **done**: the three stones rise over the hero, fly into the
shield and shatter it; then its eye opens only once its wisps are gone.

### The ending

- The Overmind dies. The mothership shakes and starts to fall. **done**: a
  short escape: the hero runs back to the portal through the falling ship
  before a 40 second clock runs out, while pieces of the ceiling crash down
  and heaps of wreckage block the straight way (the freed knights wait by
  the portal).
- The ship falls into the sea off the Sunny Shore. **done**: an ending in
  pictures, like the opening pages: the ship falls, the purple fades from
  the fields, the knights come home, a feast in the village, Elder Wren
  knights the hero.
- The victory screen with the time played, the quests and the secrets.
  **ready**
- One last picture: far away, a second green star blinks. (A hook for a
  second game, or the post-game.) **done**: the last ending page, just
  before the victory screen.
- After the end. **done**: CONTINUE goes on at home in the village, where
  the five knights now stand and the villagers talk about the victory
  (Elder Wren keeps an eye on the second star). The portal in the lair has
  closed, and the purple has faded: the Corrupted Fields are the Green
  Fields again, and the woods and the Hollow are green. What is left is
  finishing the quests, secrets and pieces of heart, and the **Champion's
  Trial**: the knights hang a silver gong in the
  Proving Ring, and striking it brings the Horned Brute, the Burrower Queen
  and the Crypt Warden back one after another. The prize is the Champion's
  Crest (hearts mend while the hero is not hurt).
  **The Fallen Ship**: the crash shakes loose the rockfall in the Sunny
  Shore's east cliff, and the way leads to a broken piece of the mothership
  on the beach, where the last aliens hold out. Inside lies the **scout
  eye**, the eye the aliens spied on the kingdom with: the map now shows
  where things are still hidden. Elder Wren looks into it and sees the
  second green star (the hook for a second game); Pip wants to hear all
  about it.
  **Hero Mode**: a won adventure unlocks a harder new game (tougher foes
  that hit twice as hard, fewer hearts), for a second run through the story.

## Optional on the way

These stay as they are: side quests reward exploring, never block the story.

- Bram's lost goat, Nell's lucky shell, Rowan's hunt and archery range,
  Doran's lucky pickaxe, the golden carp, the Gull Cliffs (feather cloak),
  the Proving Ring, the Alien Hatchery (wind boots), Vesper's fallen stars
  (at night, the Moon Pendant), the stray dog and the six buried things it
  digs up, Hedda's iron and starmetal mail and the Starmetal Edge (forged from alien scrap).
- Sixteen pieces of heart and the secrets Orla can hint at.

## The order a player meets things

1. Village, the sword (ruins), the fields, the Crystal Cave (bow)
2. The fields' crystals, the Alien Lair, **Horned Brute**
3. Back to Elder Wren: the three Kingstones
4. Any order: woods and Hollow (**Burrower Queen**) then the mine; the Old
   Well (**Great Hopper**); the shrine and crypt (**Crypt Warden**)
5. The portal, the mothership, the knights in their pods
6. The core, **the Overmind**, the escape, the ending

The bow comes before the lair, bombs before the well, the lantern before the
crypt, so the shop and the side quests are the way to get ready.

## What to build, in order

Each step leaves the game playable from start to finish.

1. **The three Kingstones as items** (three icons and messages, saved like
   other items), and three new steps in the main quest in
   `data/world/journal.json`. **Done.**
2. **Elder Wren's story** after the Brute falls, and new lines for the
   villagers who should react (Pip, Mira, Orla). **Done**: Elder Wren,
   Guard Oswin, Mira, Pip and Orla follow the story to its end.
3. **The portal waits for the stones**: it opens after the Brute but sends
   the hero back with a message until all three stones are carried.
   **Done.**
4. **The stones in their places**: the far end of the Old Mine, the Great
   Hopper's den, and Captain Aldric in the crypt. **Done.**
5. **The Crypt Warden**: a new boss in the crypt (a knight in purple
   alien growths: sword swings, a charge, parasites at half health), and
   Captain Aldric who wakes after it. He then lives in the village.
   **Done.**
6. **The knights in pods** on the mothership. **Done.**
7. **The Overmind's shield** breaks for good with the stones. **Done.**
8. **The escape and the ending pages**, then the victory screen.
   **Done.**
9. **A title**: the game is called *Starfall Kingdom*. **Done.**

## Decided

- The hero is called **Hydra** (they/them). Elder Wren, Mira and Pip call
  them by name, and the opening and ending pages name them.
- The Kingstones can be found in any order.
- The escape at the end is timed: 40 seconds (Escape Time in
  `src/main/ship_escape.gd` changes it).
- The game is called **Starfall Kingdom**.

## Questions for you

- Is Captain Aldric married to Mira the baker, or someone else's family?
