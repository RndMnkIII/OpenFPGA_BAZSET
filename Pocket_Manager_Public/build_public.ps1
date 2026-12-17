$ErrorActionPreference="Stop"
Set-Location $PSScriptRoot
$csc=Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /platform:x64 /optimize+ /out:BAZSET_Pocket_Manager_Public.exe /win32icon:theme\bazset.ico /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Web.Extensions.dll /r:System.Xml.dll PublicWindow.cs PlatformMarquees.cs InstalledInventory.cs InstalledInventoryView.cs PocketCoreEngine.cs ArcadeTheme.cs CardDrive.cs CardGuard.cs CardValidation.cs CardFiles.cs CardMaintenance.cs PocketCardSetup.cs CoreRemoval.cs GalleryRemoval.cs CatalogueArtwork.cs PocketArtwork.cs PackageTransfer.cs RomNames.cs InstalledVersions.cs TimedWebClient.cs ManagerUpdate.cs PortableUpdate.cs AssemblyInfo.cs ImportedMra.cs MraImportWindow.cs
if($LASTEXITCODE -ne 0){throw "Public build failed"}

