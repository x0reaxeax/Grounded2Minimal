$ErrorActionPreference = 'Stop'
$root = 'C:\Users\nathe\Documents\Github\Grounded2Minimal'
$csvPath = Join-Path $root 'tools\remote-web\data\items.csv'
$invPath = Join-Path $root 'tools\remote-web\data\inventory.json'
$hppPath = Join-Path $root 'Grounded2Minimal\RemoteCatalogData.hpp'
$iconUrl = 'https://static.metaforge.app/grounded2/MapIcons/T_UI_MapMarker_POI.png'
$sub = 'Landmarks'

# Metaforge listing names + wiki Sites & Wonders overrides for missing pages
$names = [ordered]@{
  # Metaforge page/list hits
  POIAugustaAntCave = 'Ant Cave'
  POIAugustaBaseball = 'Autographed Baseball'
  POIAugustaBackpack = 'Backpack'
  POIAugustaTarantulaArena = 'Battlefield 1992'
  POIAugusta_Binoculars = 'Binoculars'
  POIAugustaBriefcase = 'Briefcase'
  POIAugustaBusterCapGun = 'Buster Cap Gun'
  POIAugustaCalculator = 'Calculator'
  POIAugusta_CanGarden = 'Can Garden'
  POIAugustaCandyLab = 'Candy Processing Facility'
  POIAugustaCeremonyPamphlet = 'Ceremony Pamphlet'
  POIAugusta_CommemorativeMilkCarton = 'Commemorative Milk Carton'
  POIAugusta_CorrodedWateringCan = 'Corroded Watering Can'
  POIAugustaMIXR_A = 'Croquet Court Area MIX.R'
  POIAugustaTarantulaTerrarium = 'Empty Terrarium'
  POIAugustaFairyHouse = 'Fairy Garden House'
  POIAugusta_GlowingFissure = 'Glowing Fissure'
  POIAugustaMIXR_Greenhouse = 'Greenhouse MIX.R'
  POIAugusta_Hammer = 'Hammer'
  POIAugustaHatcheryAnthill_North = 'Hatchery Anthill: North Entrance'
  POIAugustaHatcheryAnthill_South = 'Hatchery Anthill: South Entrance'
  POIAugustaBURGL = 'Headless BURG.L'
  POIAugusta_HighHeel = 'High Heel'
  POIAugustaNewsCamera = 'KLBB11 News Camera'
  POIAugustaMeltedArmyMen = 'Melted Army Men'
  POIAugustaMemorialCrate = 'Memorial Crate'
  POIAugustaMinotaurMyrmidonBook = 'Minotaurs and Myrmidons Handbook'
  POIAugusta_MoistureMeter = 'Moisture Meter'
  POIAugustaNetworkCenter = 'Network Center Entrance'
  POIAugusta_OGRE_Labs = 'O.G.R.R. Labs'
  POIAugusta_GrowingPod = 'Ominent Field Archives'
  POIAugustaOminentOnboardingFacility = 'Ominent Onboarding Facility'
  POIAugusta_Omnignome = 'Omni-Gnome'
  POIAugusta_PackOfCards = 'Pack of Cards'
  POIAugustaLunchbox = 'Pebble Village Lunchbox'
  POIAugustaPicnicFridgeCooler = 'Picnic Fridge Cooler'
  POIAugustaOutpost_Ceremony = 'Ranger Outpost: Ceremony'
  POIAugustaOutpost_FirePit = 'Ranger Outpost: Fire Pit'
  POIAugustaOutpost_FlowerBed = 'Ranger Outpost: Flower Bed'
  POIAugustaOutpost_Greenhouse = 'Ranger Outpost: Greenhouse'
  POIAugustaOutpost_IceCart = 'Ranger Outpost: Ice Cream Cart'
  POIAugustaOutpost_ParkBench = 'Ranger Outpost: Park Bench'
  POIAugustaOutpost_Pergola = 'Ranger Outpost: Pergola'
  POIAugustaOutpost_PineHill = 'Ranger Outpost: Pine Hill'
  POIAugustaOutpost_PumpkinPatch = 'Ranger Outpost: Pumpkin Patch'
  POIAugustaOutpost_RoseGarden = 'Ranger Outpost: Rose Garden'
  POIAugustaOutpost_Snackbar = 'Ranger Outpost: Snackbar'
  POIAugustaOutpost_Statue = 'Ranger Outpost: Statue'
  POIAugustaOutpost_Wall = 'Ranger Outpost: The Wall'
  POIAugustaOutpost_TrashBags = 'Ranger Outpost: Trash Bags'
  POIAugustaOutpost_VeggieGarden = 'Ranger Outpost: Veggie Garden'
  POIAugusta_RewoundTapeCassette = 'Rewound Tape Cassette'
  POIAugusta_SabotagedMeter = 'Sabotaged Meter'
  POIAugusta_ScarecrowEntrance = 'Scarecrow Entrance'
  POIAugustaAmplifier = 'Shlapz Amplifier'
  POIAugusta_ShlapzGrooveDisk = 'Shlapz Groovedisk'
  POIAugustaMicrophone = 'Shlapz Microphone'
  POIAugustaPortableMusicPlayer = 'Shlapz Portable Music Player'
  POIAugustaRootAnthill = 'Snackbar Anthill'
  POIAugusta_SnappedMallet = 'Snapped Mallet'
  POIAugustaSpiderDenAnthill_North = 'Spider Den Anthill: North Entrance'
  POIAugustaSpiderDenAnthill_South = 'Spider Den Anthill: South Entrance'
  POIAugustaStatueCheckpoint = 'Statue Checkpoint'
  POIAugustaStatueAscent_North = 'Statue: Northern Ascent'
  POIAugustaStatueAscent_South = 'Statue: Southern Ascent'
  POIAugusta_TeddyBear = 'Teddy Bear'
  POIAugustaTennisBall = 'Tennis Ball'
  POIAugusta_SadStab = 'The Sad Stab'
  POIAugusta_Thermometer = 'Thermometer'
  POIAugusta_ToppledFlowerPot = 'Toppled Flower Pot'
  POIAugustaToxicAnthill_East = 'Toxic Anthill: East Entrance'
  POIAugustaToxicAnthill_North = 'Toxic Anthill: North Entrance'
  POIAugustaToxicAnthill_South = 'Toxic Anthill: South Entrance'
  POIAugusta_WarTornAnthill_East = 'War-Torn Anthill: East Entrance'
  POIAugusta_WarTornAnthill_West = 'War-Torn Anthill: West Entrance'
  POIAugustaCellphone = 'Wayward Phone'
  POIAugusta_WinningJuiceBox = 'Winning Juice Box'
  POIAugusta_YokedGirthPolaria = 'Yoked Girth in Polaria'
  POIAugustaYokedGirthPackaging = 'Yoked Girth Magazine Ad'

  # Wiki Sites & Wonders (missing Metaforge pages)
  POIAugusta_4LeafClover = '4 Leaf Clover'
  POIAugusta_AbyssAntenna_DigSite = 'Dig Site Antenna'
  POIAugusta_AbyssAntenna_HighGround = 'High Ground Antenna'
  POIAugusta_AbyssAntenna_Plateau = 'Plateau Antenna'
  POIAugusta_BikeHelmet = 'Bike Helmet'
  POIAugusta_BridgeGnome = 'Bridge Gnome'
  POIAugusta_CAPZ_1 = 'CAPZ #1 - Zozo Bear'
  POIAugusta_CAPZ_2 = 'CAPZ #2 - Sesame'
  POIAugusta_CAPZ_3 = 'CAPZ #3 - Anwen'
  POIAugusta_CAPZ_4 = 'CAPZ #4 - Murphy'
  POIAugusta_CAPZ_5 = 'CAPZ #5 - Henry'
  POIAugusta_CAPZ_6 = 'CAPZ #6 - Celes'
  POIAugusta_CAPZ_7 = 'CAPZ #7 - Milou'
  POIAugusta_CAPZ_8 = 'CAPZ #8 - Toupie'
  POIAugusta_CAPZ_9 = 'CAPZ #9 - Monsieur Moustache'
  POIAugusta_CAPZ_10 = 'CAPZ #10 - Van'
  POIAugusta_CAPZ_11 = 'CAPZ #11 - Red'
  POIAugusta_CAPZ_12 = 'CAPZ #12 - Betty'
  POIAugusta_CAPZ_13 = 'CAPZ #13 - Chibini'
  POIAugusta_CAPZ_14 = 'CAPZ #14 - Scout'
  POIAugusta_CAPZ_15 = 'CAPZ #15 - Drako'
  POIAugusta_Controller = 'Controller'
  POIAugusta_CrocodileChewToy = 'Crocodile Chew Toy'
  POIAugusta_DigitalWatch = 'Digital Watch'
  POIAugusta_DivingStation = 'Diving Station'
  POIAugusta_Earring = 'Star-Shaped Earring'
  POIAugusta_EarthMover = 'Earth Mover'
  POIAugusta_FishSkeleton = 'Fish Skeleton'
  POIAugusta_Flashlight = 'Flashlight'
  POIAugusta_GasCan = 'Gas Can'
  POIAugusta_HangingShoes = 'Stinky Shoes'
  POIAugusta_LizardBoss = "King Dozer's Den"
  POIAugusta_MarbleField = 'Marble Field'
  POIAugusta_MarmotsBaseballCap = 'Marmots Baseball Cap'
  POIAugusta_MoneyHolder = 'Money Holder'
  POIAugusta_MonitoringStation = 'Abyss Monitoring Station'
  POIAugusta_Nest = "Crow's Nest"
  POIAugusta_PaperBoat = 'Paper Boat'
  POIAugusta_PirateShip = 'Pirate Ship'
  POIAugusta_PondJockeyAquarium = 'Pond Jockey Aquarium'
  POIAugusta_PrincessPolaria = 'Princess Blizz'
  POIAugusta_ReelbertToy = 'Reelbert'
  POIAugusta_RubberDuck1 = 'Rubber Duck #1'
  POIAugusta_RubberDuck2 = 'Rubber Duck #2'
  POIAugusta_RubberDuck4 = 'Rubber Duck #4'
  POIAugusta_SinkholeAnthill_East = 'Sinkhole Anthill: East Entrance'
  POIAugusta_SinkholeAnthill_South = 'Sinkhole Anthill: South Entrance'
  POIAugusta_SinkholeAnthill_West = 'Sinkhole Anthill: West Entrance'
  POIAugusta_SunkenBaseballCap = 'Sunken Baseball Cap'
  POIAugusta_SunkenBirdhouse = 'Sunken Birdhouse'
  POIAugusta_SunkenCassette = 'Sunken Cassette'
  POIAugusta_SunkenEarring = 'Sunken Earring'
  POIAugusta_SunkenLibraryCard = 'Sunken Library Card'
  POIAugusta_TackleBox = 'Tackle Box'
  POIAugusta_TeenMemorial = 'Memorial'
  POIAugusta_TheAbyss = 'The Abyss'
  POIAugusta_ToyBarn = 'Monster Barn'
  POIAugusta_ToyBarnSilo = 'Toy Barn Silo'
  POIAugusta_TrappedShark = 'Trapped Shark'
  POIAugusta_UnderwaterRuins = 'Underwater Ruins'
  POIAugusta_WoodchucksBaseballCap = 'Woodchucks Baseball Cap'
  POIAugusta_WoodPile_Entrance = 'Wood Pile Termite Nest Entrance'
  POIAugusta_WoodPile_Entrance_Secret = 'Wood Pile Termite Nest Secret Entrance'
  POIAugusta_WoodPile_SacrificialPit = 'Sacrificial Pit'
  POIAugustaMIXR_Resting = 'Skunk Pond Area MIX.R'
  POIAugustaOutpost_Abyss = 'Ranger Outpost: Abyssal Caves'
  POIAugustaOutpost_AbyssLanding = 'Ranger Outpost: Landing Platform'
  POIAugustaOutpost_Bayou = 'Ranger Outpost: Bridge'
  POIAugustaOutpost_Mountains = 'Ranger Outpost: Gnarly Bark'
  POIAugustaOutpost_Pondside = 'Ranger Outpost: Skunk Pond'
  POIAugustaCassetteTape = 'Cassette Tape'
  POIAugustaSquirtsCarton = "Squirt's Carton"
}

function Humanize-LandmarkId([string]$id) {
  $s = $id -replace '^POIAugusta_?',''
  $s = $s -replace '_',' '
  $s = [regex]::Replace($s, '([a-z])([A-Z])', '$1 $2')
  $s = [regex]::Replace($s, '([A-Z]+)([A-Z][a-z])', '$1 $2')
  $s = $s -replace '\s+',' '
  return $s.Trim()
}

function Escape-CsvField([string]$s) { '"' + ($s -replace '"','""') + '"' }

$inv = Get-Content $invPath -Raw | ConvertFrom-Json
$landmarkIds = @()
foreach ($p in $inv.items.PSObject.Properties) {
  $v = $p.Value
  if ($v.Count -ge 3 -and $v[1] -eq 'Key Items' -and $v[2] -eq 'Landmarks') {
    $landmarkIds += $p.Name
  }
}

$applied = 0
$fromMap = 0
$fromHumanize = 0
foreach ($id in $landmarkIds) {
  if ($names.Contains($id)) {
    $label = $names[$id]
    $fromMap++
  } else {
    $label = Humanize-LandmarkId $id
    $fromHumanize++
  }
  $inv.items.$id = @($label, 'Key Items', $sub)
  if ($inv.icons.PSObject.Properties.Name -contains $id) {
    $inv.icons.$id = $iconUrl
  } else {
    $inv.icons | Add-Member -NotePropertyName $id -NotePropertyValue $iconUrl -Force
  }
  $applied++
}

$inv.counts.items = @($inv.items.PSObject.Properties).Count
$inv.counts.icons = @($inv.icons.PSObject.Properties).Count
$inv.generatedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')
$inv.source = 'Landmarks: wiki/Metaforge names + shared POI map icon'
[IO.File]::WriteAllText($invPath, ($inv | ConvertTo-Json -Compress -Depth 20))

# CSV
$lines = [IO.File]::ReadAllLines($csvPath)
$out = New-Object System.Collections.Generic.List[string]
$out.Add($lines[0]) | Out-Null
$seen = @{}
for ($i = 1; $i -lt $lines.Length; $i++) {
  $line = $lines[$i]
  if ($line -match '^"([^"]*)","((?:[^"]|"")*)","((?:[^"]|"")*)","((?:[^"]|"")*)","((?:[^"]|"")*)"$') {
    $cn = $Matches[1]; $label = $Matches[2] -replace '""','"'; $cat = $Matches[3] -replace '""','"'; $s = $Matches[4] -replace '""','"'; $has = $Matches[5] -replace '""','"'
  } else { $out.Add($line) | Out-Null; continue }
  if ($seen.ContainsKey($cn)) { continue }
  $seen[$cn] = $true
  if ($landmarkIds -contains $cn) {
    if ($names.Contains($cn)) { $label = $names[$cn] }
    else { $label = Humanize-LandmarkId $cn }
    $s = $sub
    $has = 'True'
  }
  $out.Add((Escape-CsvField $cn) + ',' + (Escape-CsvField $label) + ',' + (Escape-CsvField $cat) + ',' + (Escape-CsvField $s) + ',' + (Escape-CsvField $has)) | Out-Null
}
[IO.File]::WriteAllLines($csvPath, $out)

# HPP names + icons (full URL supported by remote UI)
$hpp = [IO.File]::ReadAllText($hppPath)
foreach ($id in $landmarkIds) {
  if ($names.Contains($id)) { $name = $names[$id] } else { $name = Humanize-LandmarkId $id }
  $esc = $name.Replace('\','\\').Replace('"','\"')
  $hpp = [regex]::Replace($hpp, '"' + [regex]::Escape($id) + '"\s*:\s*\["[^"]*"', ('"' + $id + '":["' + $esc + '"'))
  if ($hpp -match ('"' + [regex]::Escape($id) + '"\s*:\s*"[^"]*"')) {
    # replace existing icon value (png or full url)
    $hpp = [regex]::Replace($hpp, '"' + [regex]::Escape($id) + '"\s*:\s*"[^"]*"', ('"' + $id + '":"' + $iconUrl + '"'), 1)
  } else {
    $hpp = [regex]::Replace($hpp, '(kIconByIdJson\s*=\s*\r?\nR"CATALOG\(\{)', ('$1"' + $id + '":"' + $iconUrl + '",'), 1)
  }
}
[IO.File]::WriteAllText($hppPath, $hpp)

$inv2 = Get-Content $invPath -Raw | ConvertFrom-Json
Write-Host "applied=$applied mapped=$fromMap humanized=$fromHumanize"
@(
  'POIAugusta_CAPZ_1','POIAugustaCandyLab','POIAugustaBURGL','POIAugusta_TeenMemorial',
  'POIAugustaOutpost_Mountains','POIAugusta_HangingShoes','POIAugusta_LizardBoss','POIAugusta_4LeafClover'
) | ForEach-Object {
  "$_ | $($inv2.items.$_[0]) | icon=$([bool]$inv2.icons.$_)"
}
$stillPrefix = @($landmarkIds | Where-Object { $inv2.items.$_[0] -like 'POIAugusta*' }).Count
Write-Host "still have POIAugusta in label: $stillPrefix"
