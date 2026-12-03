$ErrorActionPreference = 'Stop'
$root = 'C:\Users\nathe\Documents\Github\Grounded2Minimal'
$csvPath = Join-Path $root 'tools\remote-web\data\items.csv'
$invPath = Join-Path $root 'tools\remote-web\data\inventory.json'
$hppPath = Join-Path $root 'Grounded2Minimal\RemoteCatalogData.hpp'

# Metaforge Notes (game ClassName -> display name + icon)
# Alias pages used for a few mismatched Metaforge IDs.
$noteFixes = [ordered]@{
  AbysmalTrainingNote = @{ Name='Abysmal Training'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  AllianceUnlikelyNote = @{ Name='Alliance Unlikely'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  ArchiveNote = @{ Name='State of the Archive Door'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  BiologyNote = @{ Name='Raw Science Influence on Aquatic Life Development'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  BlackAnthill1Note = @{ Name='A Fortuitous Beginning'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  BlackAnthill2Note = @{ Name='Science Interrupted'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  BlackAnthillVNote = @{ Name='Completed To-Do List'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  EvacChecklistNote = @{ Name='Evacuation Checklist'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  FailedRescueNote = @{ Name='A Failed Rescue'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  FinallyMadeItNote = @{ Name='Finally Made It Out'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  FissureReportNote = @{ Name='Early Observations'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  ForgottenReportNote = @{ Name='Forgotten Report'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  HAMSReduxNote = @{ Name='Tapped Out on Tully'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  IndependenceNote = @{ Name='Declaration of Independence'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  InvitationNote = @{ Name='An Invitation'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  LadybugLoreNote = @{ Name='An Official Proposal'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  LizardLoreNote = @{ Name='An Official Counter-Proposal'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  MessageSheetNote = @{ Name='Message Sheet'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  OgreTestNote = @{ Name='Applied O.G.R.R. Test 3'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  PapaToeBiterNote = @{ Name='A Big Huge Scary Papa'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  PlanterMemoNote = @{ Name='For Marty'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  RedactionListNote = @{ Name='Redaction List'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  RequisitionFormNote = @{ Name='Requisition Form'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  RobotGuidelinesNote = @{ Name='Robot Interaction Guidelines'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  ScribbledWarningNote = @{ Name='Scribbled Warning'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  SnackbarAnthillNote = @{ Name='New Omni-Tool Shovel Upgrade!'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  SoggyJournalNote = @{ Name='Soggy Journal'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  SourInsectsNote = @{ Name='The Popping Point'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  SourPoolNote = @{ Name='Do Not Sip the Sour'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  SourResearchNote = @{ Name='On the Origin of Sour'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  SourStorageNote = @{ Name='Storage Instructions'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  StatueCheckpointNote = @{ Name='Sign-In Sheet'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  SteamedScienceNote = @{ Name='Steamed Science'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  TermiteDayOneNote = @{ Name='Termite Nest Research, Day One'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  TermiteDaySevenNote = @{ Name='Termite Nest Research, Day Seven'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  TermiteDayThreeNote = @{ Name='Termite Nest Research, Day Three'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  UnsentMessageNote = @{ Name='Unsent Message'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  WarTornReport1Note = @{ Name='Scouting Report: Promising Anthill'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  WarTornReport2Note = @{ Name='Scouting Report: Do Not Cross Anthill'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  WatchOutNote = @{ Name='Watch Out For Wheels'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  WoollyAphidsNote = @{ Name='Getting Chilly Out There'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  WorkAssignmentsNote = @{ Name='Work Assignments'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  WornPamphletNote = @{ Name='Worn Pamphlet'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }
  ZiplineTestNote = @{ Name='Zipline Test Plan'; Icon='ICO_ElectroFolder_A.png'; Sub='Notes' }

  # Metaforge categorizes these as Audio Logs (cassette icon)
  CPFPivotNote = @{ Name='Hot New Assignment'; Icon='ICO_Cassette_Tape_01.png'; Sub='Audio Logs' }
  KeyLimeNote = @{ Name=('Quick Reminder About ' + [char]0x201C + 'Project Key Lime' + [char]0x201D); Icon='ICO_Cassette_Tape_01.png'; Sub='Audio Logs' }
  PumpkinPivotNote = @{ Name='Turning a New Leaf'; Icon='ICO_Cassette_Tape_01.png'; Sub='Audio Logs' }
}

$toolFixes = [ordered]@{
  Omnitool = @{ Name='Omni-Tool'; Icon='ICO_Omni_Axe.png'; Sub='Tools' }
  Omnitool_Ally = @{ Name='Omni-Axe'; Icon='ICO_Omni_Custom_Ally.png'; Sub='Tools' }
  Omnitool_Max = @{ Name='Omni-Axe'; Icon='ICO_Omni_Custom_Max.png'; Sub='Tools' }
  Omnitool_Pete = @{ Name='Omni-Axe'; Icon='ICO_Omni_Custom_Pete.png'; Sub='Tools' }
  Omnitool_Willow = @{ Name='Omni-Axe'; Icon='ICO_Omni_Custom_Willow.png'; Sub='Tools' }
  OmniToolChopping_Tier0 = @{ Name='Omni-Axe Tier 0'; Icon='ICO_Omni_Axe.png'; Sub='Tools' }
  OmniToolChopping_Tier1 = @{ Name='Omni-Axe Tier 1'; Icon='ICO_Omni_Axe.png'; Sub='Tools' }
  OmniToolChopping_Tier2 = @{ Name='Omni-Axe Tier 2'; Icon='ICO_Omni_Axe.png'; Sub='Tools' }
  OmniToolChopping_Tier3 = @{ Name='Omni-Axe Tier 3'; Icon='ICO_Omni_Axe.png'; Sub='Tools' }
  OmniToolChopping_Tier4 = @{ Name='Omni-Axe Tier 4'; Icon='ICO_Omni_Axe.png'; Sub='Tools' }
  OmniToolChopping_Tier5 = @{ Name='Omni-Axe Tier 5'; Icon='ICO_Omni_Axe.png'; Sub='Tools' }
  OmniToolDigging_Tier0 = @{ Name='Omni-Shovel Tier 0'; Icon='ICO_Omni_Shovel.png'; Sub='Tools' }
  OmniToolDigging_Tier1 = @{ Name='Omni-Shovel Tier 1'; Icon='ICO_Omni_Shovel.png'; Sub='Tools' }
  OmniToolDigging_Tier2 = @{ Name='Omni-Shovel Tier 2'; Icon='ICO_Omni_Shovel.png'; Sub='Tools' }
  OmniToolDigging_Tier3 = @{ Name='Omni-Shovel Tier 3'; Icon='ICO_Omni_Shovel.png'; Sub='Tools' }
  OmniToolDigging_Tier4 = @{ Name='Omni-Shovel Tier 4'; Icon='ICO_Omni_Shovel.png'; Sub='Tools' }
  OmniToolMining_Tier0 = @{ Name='Omni-Hammer Tier 0'; Icon='ICO_Omni_Hammer.png'; Sub='Tools' }
  OmniToolMining_Tier1 = @{ Name='Omni-Hammer Tier 1'; Icon='ICO_Omni_Hammer.png'; Sub='Tools' }
  OmniToolMining_Tier2 = @{ Name='Omni-Hammer Tier 2'; Icon='ICO_Omni_Hammer.png'; Sub='Tools' }
  OmniToolMining_Tier3 = @{ Name='Omni-Hammer Tier 3'; Icon='ICO_Omni_Hammer.png'; Sub='Tools' }
  OmniToolMining_Tier4 = @{ Name='Omni-Hammer Tier 4'; Icon='ICO_Omni_Hammer.png'; Sub='Tools' }
  OmniToolMining_Tier5 = @{ Name='Omni-Hammer Tier 5'; Icon='ICO_Omni_Hammer.png'; Sub='Tools' }
  OmniToolRepairing_Tier0 = @{ Name='Omni-Wrench Tier 0'; Icon='ICO_Omni_Repair.png'; Sub='Tools' }
  OmniToolRepairing_Tier1 = @{ Name='Omni-Wrench Tier 1'; Icon='ICO_Omni_Repair.png'; Sub='Tools' }
  OmniToolRepairing_Tier2 = @{ Name='Omni-Wrench Tier 2'; Icon='ICO_Omni_Repair.png'; Sub='Tools' }
  OmniToolRepairing_Tier3 = @{ Name='Omni-Wrench Tier 3'; Icon='ICO_Omni_Repair.png'; Sub='Tools' }
  OmniToolUnderwaterHarvesting_Tier0 = @{ Name='Omni-Clipper Tier 0'; Icon='T_UI_OmniDagger.png'; Sub='Tools' }
  OmniToolUnderwaterHarvesting_Tier1 = @{ Name='Omni-Clipper Tier 1'; Icon='T_UI_OmniDagger.png'; Sub='Tools' }
  OmniToolUnderwaterHarvesting_Tier2 = @{ Name='Omni-Clipper Tier 2'; Icon='T_UI_OmniDagger.png'; Sub='Tools' }
  OmniToolUnderwaterHarvesting_Tier3 = @{ Name='Omni-Clipper Tier 3'; Icon='T_UI_OmniDagger.png'; Sub='Tools' }
}

$fixes = [ordered]@{}
foreach ($k in $noteFixes.Keys) { $fixes[$k] = $noteFixes[$k] }
foreach ($k in $toolFixes.Keys) { $fixes[$k] = $toolFixes[$k] }

function Escape-CsvField([string]$s) {
  if ($null -eq $s) { return '""' }
  return '"' + ($s -replace '"','""') + '"'
}

# --- Clean + update items.csv (line-based; join broken ClassName wraps) ---
$rawLines = [IO.File]::ReadAllLines($csvPath)
$joined = New-Object System.Collections.Generic.List[string]
for ($i = 0; $i -lt $rawLines.Length; $i++) {
  $line = $rawLines[$i]
  # Incomplete opening ClassName quote with no comma yet: "Besti
  while ($i + 1 -lt $rawLines.Length -and $line -match '^"[A-Za-z0-9_]*$' -and $rawLines[$i + 1] -match '^[A-Za-z0-9_]+"') {
    $line = $line + $rawLines[$i + 1]
    $i++
  }
  if (-not [string]::IsNullOrWhiteSpace($line)) { $joined.Add($line) | Out-Null }
}

$rows = New-Object System.Collections.Generic.List[object]
$seenCsv = @{}
for ($i = 1; $i -lt $joined.Count; $i++) {
  $line = $joined[$i]
  # Prefer regex parse for standard 5-field rows
  if ($line -match '^"([^"]*)","((?:[^"]|"")*)","((?:[^"]|"")*)","((?:[^"]|"")*)","((?:[^"]|"")*)"$') {
    $cn = $Matches[1]
    $label = $Matches[2] -replace '""','"'
    $cat = $Matches[3] -replace '""','"'
    $sub = $Matches[4] -replace '""','"'
    $has = $Matches[5] -replace '""','"'
  } else {
    # Fallback: split on ","
    $parts = [regex]::Split($line, '","')
    if ($parts.Count -lt 5) { Write-Host ("SKIP bad csv line: " + $line.Substring(0, [Math]::Min(80, $line.Length))); continue }
    $cn = $parts[0].TrimStart('"')
    $label = $parts[1]
    $cat = $parts[2]
    $sub = $parts[3]
    $has = $parts[4].TrimEnd('"')
  }
  if ([string]::IsNullOrWhiteSpace($cn) -or $cn -match "`r|`n") { continue }
  if ($seenCsv.ContainsKey($cn)) { continue }
  $seenCsv[$cn] = $true
  if ($fixes.Contains($cn)) {
    $label = $fixes[$cn].Name
    if ($fixes[$cn].Sub) { $sub = $fixes[$cn].Sub }
    if ($fixes[$cn].Icon) { $has = 'True' }
  }
  $rows.Add([pscustomobject]@{ ClassName=$cn; Label=$label; Category=$cat; Subcategory=$sub; HasIcon=$has }) | Out-Null
}
foreach ($id in $fixes.Keys) {
  if (-not $seenCsv.ContainsKey($id)) {
    $rows.Add([pscustomobject]@{
      ClassName=$id
      Label=$fixes[$id].Name
      Category='Key Items'
      Subcategory=$fixes[$id].Sub
      HasIcon=$(if ($fixes[$id].Icon) {'True'} else {'False'})
    }) | Out-Null
  }
}
$sorted = $rows | Sort-Object ClassName
$outCsv = New-Object System.Collections.Generic.List[string]
$outCsv.Add('"ClassName","Label","Category","Subcategory","HasIcon"') | Out-Null
foreach ($r in $sorted) {
  $outCsv.Add( ((Escape-CsvField $r.ClassName) + ',' + (Escape-CsvField $r.Label) + ',' + (Escape-CsvField $r.Category) + ',' + (Escape-CsvField $r.Subcategory) + ',' + (Escape-CsvField $r.HasIcon)) ) | Out-Null
}
[IO.File]::WriteAllLines($csvPath, $outCsv)

# --- inventory.json ---
$inv = Get-Content $invPath -Raw | ConvertFrom-Json

# Drop corrupt newline keys
$badKeys = @()
foreach ($p in @($inv.items.PSObject.Properties)) {
  if ($p.Name -match "`r|`n") { $badKeys += $p.Name }
}
foreach ($k in $badKeys) {
  $inv.items.PSObject.Properties.Remove($k)
  if ($inv.icons.PSObject.Properties.Name -contains $k) {
    $inv.icons.PSObject.Properties.Remove($k)
  }
  Write-Host ("Removed corrupt key: " + ($k -replace "`r",'<CR>' -replace "`n",'<LF>'))
}

foreach ($id in $fixes.Keys) {
  $name = $fixes[$id].Name
  $icon = $fixes[$id].Icon
  $sub = $fixes[$id].Sub
  if ($inv.items.PSObject.Properties.Name -contains $id) {
    $cat = $inv.items.$id[1]
    if (-not $cat) { $cat = 'Key Items' }
    $inv.items.$id = @($name, $cat, $sub)
  } else {
    $inv.items | Add-Member -NotePropertyName $id -NotePropertyValue @($name, 'Key Items', $sub) -Force
  }
  if ($icon) {
    if ($inv.icons.PSObject.Properties.Name -contains $id) {
      $inv.icons.$id = $icon
    } else {
      $inv.icons | Add-Member -NotePropertyName $id -NotePropertyValue $icon -Force
    }
  }
}

$inv.counts.items = @($inv.items.PSObject.Properties).Count
$inv.counts.icons = @($inv.icons.PSObject.Properties).Count
$inv.generatedAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')
$inv.source = 'Metaforge hierarchy with subcategories + Notes/Tools name/icon pass'
$json = $inv | ConvertTo-Json -Compress -Depth 20
[IO.File]::WriteAllText($invPath, $json)

# --- RemoteCatalogData.hpp ---
$hpp = [IO.File]::ReadAllText($hppPath)
foreach ($id in $fixes.Keys) {
  $name = $fixes[$id].Name
  $icon = $fixes[$id].Icon
  $escName = $name.Replace('\','\\').Replace('"','\"')
  $hpp = [regex]::Replace($hpp, '"' + [regex]::Escape($id) + '"\s*:\s*\["[^"]*"', ('"' + $id + '":["' + $escName + '"'))
  if ($icon) {
    if ($hpp -match ('"' + [regex]::Escape($id) + '"\s*:\s*"[^"]*\.png"')) {
      $hpp = [regex]::Replace($hpp, '"' + [regex]::Escape($id) + '"\s*:\s*"[^"]*\.png"', ('"' + $id + '":"' + $icon + '"'))
    } else {
      $hpp = [regex]::Replace($hpp, '(kIconByIdJson\s*=\s*\r?\nR"CATALOG\(\{)', ('$1"' + $id + '":"' + $icon + '",'), 1)
    }
  }
}
[IO.File]::WriteAllText($hppPath, $hpp)

# --- Verify ---
$inv2 = Get-Content $invPath -Raw | ConvertFrom-Json
$samples = @(
  'AbysmalTrainingNote','PapaToeBiterNote','BlackAnthill1Note','LizardLoreNote','WoollyAphidsNote',
  'WarTornReport1Note','CPFPivotNote','KeyLimeNote','OmniToolChopping_Tier1','OmniToolMining_Tier3',
  'OmniToolUnderwaterHarvesting_Tier1','Omnitool_Ally'
)
Write-Host '--- samples ---'
foreach ($id in $samples) {
  $item = $inv2.items.$id
  "$id | $($item -join ' / ') | icon=$($inv2.icons.$id)"
}
Write-Host ("notes icons set=" + @($noteFixes.Keys | Where-Object { $inv2.icons.$_ }).Count + "/" + $noteFixes.Count)
Write-Host ("tools icons set=" + @($toolFixes.Keys | Where-Object { $inv2.icons.$_ }).Count + "/" + $toolFixes.Count)
Write-Host ("csv rows=" + $sorted.Count + " inventory items=" + $inv2.counts.items + " icons=" + $inv2.counts.icons)
$corruptLeft = @($inv2.items.PSObject.Properties | Where-Object { $_.Name -match "`r|`n" }).Count
Write-Host ("corrupt keys left=" + $corruptLeft)
