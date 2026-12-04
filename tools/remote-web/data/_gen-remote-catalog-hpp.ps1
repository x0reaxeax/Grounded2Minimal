# Regenerates Grounded2Minimal/RemoteCatalogData.hpp from inventory.json.
# MSVC limits each string literal to ~16380 chars (C2026), so JSON is split into
# adjacent R"CATALOG(...)CATALOG" chunks that the compiler concatenates.
$ErrorActionPreference = 'Stop'

$root = Resolve-Path (Join-Path $PSScriptRoot '..\..\..')
$invPath = Join-Path $root 'tools\remote-web\data\inventory.json'
$hppPath = Join-Path $root 'Grounded2Minimal\RemoteCatalogData.hpp'
$chunkMax = 12000

$inv = Get-Content -LiteralPath $invPath -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $inv.items) { throw "inventory.json missing items" }
if (-not $inv.icons) { throw "inventory.json missing icons" }
if (-not $inv.summons) { throw "inventory.json missing summons" }

function Sanitize-CatalogText([string]$s) {
    if ($null -eq $s) { return '' }
    # Inventory scrapes occasionally embed CR/LF inside keys/values; those break
    # C++ raw-string chunking and MSVC C2026 limits.
    return ($s -replace '[\r\n]+', '')
}

function Escape-JsonString([string]$s) {
    if ($null -eq $s) { return '' }
    $s = Sanitize-CatalogText $s
    return ($s.Replace('\', '\\').Replace('"', '\"'))
}

function ConvertTo-CompactJson($obj) {
    return ($obj | ConvertTo-Json -Compress -Depth 20)
}

# Prefer stable key order from inventory.json property order.
function Convert-PsObjectToOrderedMap($obj) {
    $map = [ordered]@{}
    foreach ($p in $obj.PSObject.Properties) {
        $map[$p.Name] = $p.Value
    }
    return $map
}

function Build-ItemsJson($itemsObj) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('{')
    $first = $true
    foreach ($p in $itemsObj.PSObject.Properties) {
        if (-not $first) { [void]$sb.Append(',') } else { $first = $false }
        [void]$sb.Append('"')
        [void]$sb.Append((Escape-JsonString $p.Name))
        [void]$sb.Append('":')
        $val = $p.Value
        if ($val -is [System.Collections.IEnumerable] -and -not ($val -is [string])) {
            $arr = @($val)
            [void]$sb.Append('[')
            for ($i = 0; $i -lt $arr.Count; $i++) {
                if ($i -gt 0) { [void]$sb.Append(',') }
                [void]$sb.Append('"')
                [void]$sb.Append((Escape-JsonString ([string]$arr[$i])))
                [void]$sb.Append('"')
            }
            [void]$sb.Append(']')
        } else {
            [void]$sb.Append((ConvertTo-CompactJson $val))
        }
    }
    [void]$sb.Append('}')
    return $sb.ToString()
}

function Build-IconsJson($iconsObj) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('{')
    $first = $true
    foreach ($p in $iconsObj.PSObject.Properties) {
        if (-not $first) { [void]$sb.Append(',') } else { $first = $false }
        [void]$sb.Append('"')
        [void]$sb.Append((Escape-JsonString $p.Name))
        [void]$sb.Append('":"')
        [void]$sb.Append((Escape-JsonString ([string]$p.Value)))
        [void]$sb.Append('"')
    }
    [void]$sb.Append('}')
    return $sb.ToString()
}

function Format-ConcatRawChunks([string]$json) {
    $sb = New-Object System.Text.StringBuilder
    $offset = 0
    while ($offset -lt $json.Length) {
        $len = [Math]::Min($chunkMax, $json.Length - $offset)
        $chunk = $json.Substring($offset, $len)
        [void]$sb.Append('R"CATALOG(')
        [void]$sb.Append($chunk)
        [void]$sb.Append(")CATALOG`"`n")
        $offset += $len
    }
    # semicolon after last chunk line: replace final newline with ; newline
    $text = $sb.ToString()
    if ($text.EndsWith("`n")) {
        $text = $text.Substring(0, $text.Length - 1) + ";`n"
    }
    return $text
}

$itemsJson = Build-ItemsJson $inv.items
$iconsJson = Build-IconsJson $inv.icons
$summonsJson = ConvertTo-CompactJson $inv.summons

$out = New-Object System.Text.StringBuilder
[void]$out.AppendLine('#pragma once')
[void]$out.AppendLine('// Auto-generated friendly catalogs for HttpRemote UI. Do not edit by hand.')
[void]$out.AppendLine('// Source: tools/remote-web/data/inventory.json')
[void]$out.AppendLine('// Regen: tools/remote-web/data/_gen-remote-catalog-hpp.ps1')
[void]$out.AppendLine('')
[void]$out.AppendLine('namespace RemoteCatalogData {')
[void]$out.AppendLine('constexpr const char* kItemMapJson =')
[void]$out.Append((Format-ConcatRawChunks $itemsJson))
[void]$out.AppendLine('')
[void]$out.AppendLine('constexpr const char* kIconByIdJson =')
[void]$out.Append((Format-ConcatRawChunks $iconsJson))
[void]$out.AppendLine('')
[void]$out.AppendLine('constexpr const char* kSummonListJson =')
[void]$out.Append((Format-ConcatRawChunks $summonsJson))
[void]$out.AppendLine('')
[void]$out.AppendLine('} // namespace RemoteCatalogData')

$utf8NoBom = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($hppPath, $out.ToString(), $utf8NoBom)

Write-Output ("Wrote {0}" -f $hppPath)
Write-Output ("itemsJson={0} iconsJson={1} summonsJson={2}" -f $itemsJson.Length, $iconsJson.Length, $summonsJson.Length)
