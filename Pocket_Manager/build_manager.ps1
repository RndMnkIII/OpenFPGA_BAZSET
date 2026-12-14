$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$csc = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /platform:x64 /optimize+ /out:BAZSET_Pocket_Manager.exe /win32icon:theme\bazset.ico /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Web.Extensions.dll PocketManager.cs ManagerShell.cs PackageTransfer.cs PocketManagerUI.cs RomNames.cs PocketArtwork.cs InstalledVersions.cs ManagerSettings.cs ManagerUpdate.cs PortableUpdate.cs LibraryBrowser.cs LibraryActivity.cs LibraryBatchReview.cs LibraryDrive.cs CardMaintenance.cs PocketCardSetup.cs CommunityPresentation.cs CommunityGalleryWindow.cs CommunityAssets.cs FastAssetDownload.cs PocketProfile.cs CardClone.cs CoreRemoval.cs CatalogueArtwork.cs AssemblyInfo.cs
if ($LASTEXITCODE -ne 0) { throw "Compilation failed" }
