# Normalize SubResource IDs in .tscn files
# Converts named string IDs like SubResource("SomeName") to numeric SubResource(N)

$root = "c:\Users\User\Documents\GitHub\Metal-Survivors\DECOMPILED"
$files = Get-ChildItem -Path $root -Recurse -Filter "*.tscn"
$totalFixed = 0
$filesChanged = @()

foreach ($file in $files) {
    $content = Get-Content $file.FullName -Raw
    
    # Find all sub_resource id declarations: [sub_resource type="..." id="SomeName"]
    $pattern = '\[sub_resource\s+type="[^"]*"\s+id="([^"]+)"\]'
    $matches_found = [regex]::Matches($content, $pattern)
    
    if ($matches_found.Count -eq 0) {
        continue
    }
    
    # Check if any IDs are non-numeric (need fixing)
    $needsFix = $false
    foreach ($m in $matches_found) {
        $id = $m.Groups[1].Value
        if ($id -notmatch '^\d+$') {
            $needsFix = $true
            break
        }
    }
    
    if (-not $needsFix) {
        # Check for SubResource("...") with quotes (even numeric ones with quotes need fixing)
        if ($content -match 'SubResource\("') {
            $needsFix = $true
        }
    }
    
    if (-not $needsFix) {
        continue
    }
    
    # Build mapping: old_id -> new_numeric_id (in order of appearance)
    $idMap = @{}
    $counter = 1
    foreach ($m in $matches_found) {
        $oldId = $m.Groups[1].Value
        if (-not $idMap.ContainsKey($oldId)) {
            $idMap[$oldId] = $counter
            $counter++
        }
    }
    
    $newContent = $content
    
    # Replace sub_resource declarations: id="OldName" -> id="N"
    foreach ($oldId in $idMap.Keys) {
        $numId = $idMap[$oldId]
        # Escape special regex chars in the old ID
        $escapedOld = [regex]::Escape($oldId)
        
        # Replace in [sub_resource ... id="OldName"]
        $newContent = $newContent -replace ('\[sub_resource\s+(type="[^"]*")\s+id="' + $escapedOld + '"\]'), ('[sub_resource $1 id="' + $numId + '"]')
        
        # Replace SubResource("OldName") -> SubResource(N) in references
        $newContent = $newContent -replace ('SubResource\("' + $escapedOld + '"\)'), ('SubResource(' + $numId + ')')
    }
    
    if ($newContent -ne $content) {
        Set-Content -Path $file.FullName -Value $newContent -NoNewline
        $totalFixed++
        $filesChanged += $file.FullName
        
        # Count remaining string SubResource refs in this file
        $remaining = [regex]::Matches($newContent, 'SubResource\("').Count
        if ($remaining -gt 0) {
            Write-Host "WARNING: $($file.Name) still has $remaining string SubResource refs" -ForegroundColor Yellow
        } else {
            Write-Host "OK: $($file.Name) - mapped $($idMap.Count) sub_resources" -ForegroundColor Green
        }
    }
}

Write-Host "`n=== SUMMARY ===" -ForegroundColor Cyan
Write-Host "Files modified: $totalFixed" -ForegroundColor Cyan
Write-Host "Files changed:" -ForegroundColor Cyan
foreach ($f in $filesChanged) {
    Write-Host "  $f"
}

# Final check
$remainingTotal = 0
foreach ($file in $files) {
    $content = Get-Content $file.FullName -Raw
    $hits = [regex]::Matches($content, 'SubResource\("').Count
    if ($hits -gt 0) {
        Write-Host "REMAINING: $($file.Name) has $hits string SubResource refs" -ForegroundColor Red
        $remainingTotal += $hits
    }
}
Write-Host "`nTotal remaining string SubResource refs: $remainingTotal" -ForegroundColor $(if ($remainingTotal -eq 0) { 'Green' } else { 'Red' })
