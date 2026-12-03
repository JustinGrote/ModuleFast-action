param(
  $bootstrapParams,
  $imfParams,
  $Debug
)
Import-Module $PSScriptRoot/GHAUtil.psm1
Initialize-GhaEnvironment -Debug:$Debug

Write-Debug 'Env and Variables'
Write-Debug '================'
Get-ChildItem env: | Format-Table | Out-String | Write-Debug
Write-Debug '================'
Get-Variable | Format-Table | Out-String | Write-Debug
Write-Debug '================'

Write-Debug 'Bootstrapping Modulefast'
#Bootstrap the ModuleFast module
. $PSScriptRoot\ModuleFast.ps1 @bootstrapParams

if ($imfParams.Specification -and $imfParams.Path) {
  throw [ArgumentException]'Cannot specify both a path and a specification. Choose one.'
}

#Process the GHA input string into an array. This is a workaround for the fact that GitHub Actions doesn't support arrays as inputs
if ($imfParams.Specification) {
  $Specifications = [Collections.Generic.List[string]]::new()
  $CurrentSpecification = [Text.StringBuilder]::new()
  $RangeDepth = 0

  foreach ($Character in $imfParams.Specification.GetEnumerator()) {
    if ([char]::IsWhiteSpace($Character) -and $RangeDepth -eq 0) {
      if ($CurrentSpecification.Length) {
        $Specifications.Add($CurrentSpecification.ToString())
        $CurrentSpecification.Clear() | Out-Null
      }
      continue
    }

    if ($Character -in @('[', '(')) {
      $RangeDepth++
    } elseif ($Character -in @(']', ')') -and $RangeDepth -gt 0) {
      $RangeDepth--
    }
    $CurrentSpecification.Append($Character) | Out-Null
  }

  if ($CurrentSpecification.Length) {
    $Specifications.Add($CurrentSpecification.ToString())
  }
  $imfParams.Specification = $Specifications.ToArray()
}

$imfCommonParams = @{
  OutVariable = 'installedModules'
  PassThru    = $true
  Debug       = $Debug
  Verbose     = $true
  CI          = $true #For detecting lockfiles. The written CI file will be discarded.
}

Install-ModuleFast @imfParams @imfCommonParams @args

if ($installedModules) {
  '### ModuleFast Installed Modules :rocket:' | Write-GhaStepSummary
  $installedModules | Out-GhaTable
}
