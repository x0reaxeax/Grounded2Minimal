$ErrorActionPreference = "Stop"
$invPath = Join-Path $PSScriptRoot "inventory.json"
$inv = Get-Content -LiteralPath $invPath -Raw -Encoding UTF8 | ConvertFrom-Json

function Set-ItemEntry([string]$id, [string]$label, [string]$cat, [string]$sub = "") {
  $arr = @($label, $cat, $sub)
  if ($inv.items.PSObject.Properties[$id]) { $inv.items.$id = $arr }
  else { $inv.items | Add-Member -NotePropertyName $id -NotePropertyValue $arr -Force }
}
function Set-Icon([string]$id, [string]$icon) {
  if ($inv.icons.PSObject.Properties[$id]) { $inv.icons.$id = $icon }
  else { $inv.icons | Add-Member -NotePropertyName $id -NotePropertyValue $icon -Force }
}

$rows = @(
  @{Id="BossCentipedeChunk"; Label="Centipede Segment"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Centipede_Segment.png"},
  @{Id="BossCentipedeVenom"; Label="Centipede Venom"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Centipede_Venom.png"},
  @{Id="CalcinedSnailShell"; Label="Calcined Snail Fragment"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Snail_Shell_Calcined.png"},
  @{Id="Egg_Rotten_Generic"; Label="Rotten Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Meat_Spoiled.png"},
  @{Id="Egg_Rotten_Hatchable_Ant"; Label="Spoiled Meat"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Meat_Spoiled.png"},
  @{Id="Egg_Rotten_Hatchable_OrbWeaver"; Label="Spoiled Meat"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Meat_Spoiled.png"},
  @{Id="CharcoalChunk"; Label="EverChar Coal Chunk"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Charcoal_Bit.png"},
  @{Id="FuzzAphidWoolly"; Label="Woolly Aphid Fuzz"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Fuzz_WoollyAphid.png"},
  @{Id="HideChrysalis"; Label="Chrysalis Hide"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Chrysalis_Chunk.png"},
  @{Id="MushroomChunkWoozy"; Label="Spew Spore Chunk"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Woozy_Mushroom.png"},
  @{Id="OgrrGland"; Label="Buffin' Gland"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Buffin_Gland.png"},
  @{Id="RustBeetlePart"; Label="Rust Beetle Parts"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_RustBeetle_Part.png"},
  @{Id="ScorpionStripedChunk"; Label="Striped Scorpion Chunk"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_ScorpionStriped_Chunk.png"},
  @{Id="ScorpionStripedClaw"; Label="Striped Scorpion Pincer"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_ScorpionStriped_Claw.png"},
  @{Id="ScorpionStripedStinger"; Label="Striped Scorpion Stinger"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_ScorpionStriped_Stinger.png"},
  @{Id="SphereBotParts"; Label="Roby's Scrap Parts"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_RobotParts_Scrap.png"},
  @{Id="LeatherChrysalis"; Label="Chrysalis Leather"; Cat="Materials"; Sub="Natural Resources"; Icon="ICO_Chrysalis_Leather.png"},
  @{Id="LeatherLizard"; Label="Ashen Leather"; Cat="Materials"; Sub="Natural Resources"; Icon="ICO_Lizard_Leather.png"},
  @{Id="QuartzShard"; Label="Phantom Quartz Shard"; Cat="Materials"; Sub="Natural Resources"; Icon="ICO_Quartz_Phantom.png"},
  @{Id="UpgradeTier1"; Label="Brittle Bismuth Shard"; Cat="Materials"; Sub="Upgrades"; Icon="ICO_Bismuth_Supreme_Node.png"},
  @{Id="UpgradeTier2"; Label="Sturdy Bismuth Shard"; Cat="Materials"; Sub="Upgrades"; Icon="ICO_Bismuth_Sturdy_Node.png"},
  @{Id="UpgradeTier3"; Label="Supreme Bismuth Shard"; Cat="Materials"; Sub="Upgrades"; Icon="ICO_Bismuth_Supreme.png"},
  @{Id="UpgradeTierIngot1"; Label="Prismatic Glob"; Cat="Materials"; Sub="Upgrades"; Icon="ICO_Bismuth_Prismatic_Tier1.png"},
  @{Id="UpgradeTierIngot2"; Label="Prismatic Jewel"; Cat="Materials"; Sub="Upgrades"; Icon="ICO_Bismuth_Prismatic_Tier1.png"},
  @{Id="BurglOS"; Label="BURG.L OS Chip"; Cat="Key Items"; Sub="Quest Items"; Icon="ICO_TechChip_Super.png"},
  @{Id="CatTailFluff"; Label="Cattail Fluff"; Cat="Materials"; Sub="Other"; Icon="ICO_CatTailPlantFluff.png"},
  @{Id="CockroachClub"; Label="Roach Club"; Cat="Weapons"; Sub="Melee"; Icon="ICO_CockroachClub.png"},
  @{Id="CockroachMilk"; Label="Roach Milk"; Cat="Materials"; Sub="Other"; Icon="ICO_Roach_Milk.png"},
  @{Id="DandelionPuffPristine"; Label="Fluffy Dandelion Tuft"; Cat="Trinkets"; Sub=""; Icon="ICO_Dandelion.png"},
  @{Id="EelgrassStrand"; Label="Eelgrass Strand"; Cat="Materials"; Sub="Other"; Icon="ICO_EelgrassStrand.png"},
  @{Id="FertilizerPebble"; Label="Fertilizer"; Cat="Materials"; Sub="Other"; Icon="ICO_Fertlizer.png"},
  @{Id="Glass"; Label="Quartz Glass"; Cat="Materials"; Sub="Other"; Icon="ICO_Quartz_Glass.png"},
  @{Id="DirtyDrop"; Label="Dirty Drop"; Cat="Materials"; Sub="Other"; Icon=""},
  @{Id="AntEgg"; Label="Red Ant Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Ant_Egg.png"},
  @{Id="AntEggBlack"; Label="Black Ant Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Ant_Egg.png"},
  @{Id="Taming_EggAnt"; Label="Red Soldier Ant Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Hatchable_Ant_Red.png"},
  @{Id="Taming_EggOrb"; Label="Orb Weaver Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Hatchable_Spider_OrbWeaver.png"},
  @{Id="Taming_EggLadybug"; Label="Ladybug Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Hatchable_Laddybug.png"},
  @{Id="Taming_EggBlackAnt"; Label="Black Soldier Ant Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Hatchable_Ant_Black.png"},
  @{Id="Taming_EggToeBiter"; Label="Toe Biter Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Hatchable_Ant_Red.png"},
  @{Id="Taming_EggPotatoBug"; Label="Potato Bug Egg"; Cat="Materials"; Sub="Creature Parts"; Icon="ICO_Hatchable_Ant_Red.png"},
  @{Id="WorldAntBlackEgg"; Label="Black Ant Egg (World)"; Cat="Materials"; Sub="World Spawns"; Icon="ICO_Ant_Egg.png"},
  @{Id="WorldAntEgg"; Label="Red Ant Egg (World)"; Cat="Materials"; Sub="World Spawns"; Icon="ICO_Ant_Egg.png"},
  @{Id="WorldHatchableAntRedEgg"; Label="Red Soldier Ant Egg (World)"; Cat="Materials"; Sub="World Spawns"; Icon="ICO_Hatchable_Ant_Red.png"},
  @{Id="WorldCookedWeevilMeat"; Label="Weevil Roast (World)"; Cat="Materials"; Sub="World Spawns"; Icon="ICO_Meat_Cooked.png"}
)

foreach ($e in $rows) {
  Set-ItemEntry $e.Id $e.Label $e.Cat $e.Sub
  if ($e.Icon) { Set-Icon $e.Id $e.Icon }
}

$inv.summons = @(
  @{id="BP_Ant_C"; label="Ant"; category="Creatures"},
  @{id="BP_Aphid_C"; label="Aphid"; category="Creatures"},
  @{id="BP_Weevil_C"; label="Weevil"; category="Creatures"},
  @{id="BP_Grub_C"; label="Grub"; category="Creatures"},
  @{id="BP_Mite_C"; label="Mite"; category="Creatures"},
  @{id="BP_Gnat_C"; label="Gnat"; category="Creatures"},
  @{id="BP_Caterpillar_C"; label="Caterpillar"; category="Creatures"},
  @{id="BP_Ladybug_Augusta_C"; label="Ladybug"; category="Creatures"},
  @{id="BP_Snail_Base_C"; label="Snail"; category="Creatures"},
  @{id="BP_Snail_Small_C"; label="Small Snail"; category="Creatures"},
  @{id="BP_Termite_Nymph_Augusta_C"; label="Termite Larva"; category="Creatures"},
  @{id="BP_WoolyAphid_Augusta_C"; label="Wooly Aphid"; category="Creatures"},
  @{id="BP_BlueButterfly_C"; label="Blue Butterfly"; category="Creatures"},
  @{id="BP_SubjectV_C"; label="The Masked Stranger"; category="Bosses"},
  @{id="BP_SubjectV_Garden_C"; label="Subject V (T-Pose)"; category="Bosses"},
  @{id="BP_Termite_Nymph_Augusta_CentipedeMob_C"; label="Centipede Mob"; category="Bosses"},
  @{id="BP_Juicebox_ArmedRaspberry_C"; label="Juicebox: Armed Raspberry"; category="Fun"},
  @{id="BP_Juicebox_Hitmango_C"; label="Juicebox: Hitmango"; category="Fun"},
  @{id="BP_Juicebox_LemonCrime_C"; label="Juicebox: Lemon Crime"; category="Fun"},
  @{id="BP_Juicebox_PeachFuzz_C"; label="Juicebox: Peach Fuzz"; category="Fun"},
  @{id="BP_Juicebox_Tropicop_C"; label="Juicebox: Tropicop"; category="Fun"}
)

Set-Icon "BP_Ant_C" "T_UI_Tier1_RedAntWorker.png"
Set-Icon "BP_Termite_Nymph_Augusta_C" "T_UI_Tier4_TermiteLarva.png"
Set-Icon "BP_SubjectV_C" "T_UI_Boss_V_Armor_1.png"
Set-Icon "BP_SubjectV_Garden_C" "T_UI_Boss_V_Armor_1.png"

$inv.generatedAt = [DateTime]::UtcNow.ToString("o")
$inv.source = "Catalog polish: renames, world spawns, summon labels/icons, hide broken skins"

# Avoid ConvertTo-Json mangling: patch via Newtonsoft-like manual for items is hard.
# Use ConvertTo-Json carefully with depth.
$json = $inv | ConvertTo-Json -Compress -Depth 40
$utf8 = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($invPath, $json, $utf8)
Write-Output "OK wrote inventory.json bytes=$($json.Length)"