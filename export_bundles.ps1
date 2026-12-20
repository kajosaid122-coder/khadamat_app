$root = "D:\khadamat_app"

function Export-Bundle($name, $paths) {
  $out = Join-Path $root $name
  if (Test-Path $out) { Remove-Item $out -Force }
  foreach ($p in $paths) {
    $full = Join-Path $root $p
    if (Test-Path $full -PathType Leaf) {
      "=== FILE: $p ===" | Out-File $out -Append -Encoding utf8
      Get-Content $full -Raw | Out-File $out -Append -Encoding utf8
    } elseif (Test-Path $full -PathType Container) {
      Get-ChildItem $full -Recurse -Filter *.dart | ForEach-Object {
        $rel = $_.FullName.Substring($root.Length).TrimStart('\','/')
        "=== FILE: $rel ===" | Out-File $out -Append -Encoding utf8
        Get-Content $_.FullName -Raw | Out-File $out -Append -Encoding utf8
      }
    }
  }
}

Export-Bundle "part1_core_models.txt" @("pubspec.yaml", "lib/main.dart", "lib/app.dart", "lib/core", "lib/models")
Export-Bundle "part2_providers.txt" @("lib/providers")
Export-Bundle "part3_ui_rules.txt" @("lib/ui", "firebase.json", "firestore.rules")
