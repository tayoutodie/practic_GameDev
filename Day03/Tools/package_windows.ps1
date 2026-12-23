param([Parameter(Mandatory=$true)][string]$UnrealRoot)
$ErrorActionPreference = 'Stop'
$Project = (Resolve-Path "$PSScriptRoot\..\PaperPractice.uproject").Path
$Output = Join-Path (Split-Path $Project) 'BuildOutput'
$UAT = Join-Path $UnrealRoot 'Engine\Build\BatchFiles\RunUAT.bat'
if (!(Test-Path $UAT)) { throw "RunUAT.bat not found: $UAT" }
& $UAT BuildCookRun "-project=$Project" -noP4 -platform=Win64 -clientconfig=Shipping -build -cook -stage -pak -package -archive "-archivedirectory=$Output" -utf8output
if ($LASTEXITCODE -ne 0) { throw "Unreal packaging failed with exit code $LASTEXITCODE" }
Write-Host "Shipping output: $Output"
