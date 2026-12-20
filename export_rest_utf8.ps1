$root = "D:\khadamat_app"
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Export-Utf8Bundle($name, $paths, $exts) {
  $out = Join-Path $root $name
  $sb = New-Object System.Text.StringBuilder
  foreach ($p in $paths) {
    $full = Join-Path $root $p
    if (Test-Path $full -PathType Leaf) {
      [void]$sb.AppendLine("=== FILE: $p ===")
      [void]$sb.AppendLine([System.IO.File]::ReadAllText($full, $utf8))
    } elseif (Test-Path $full -PathType Container) {
      Get-ChildItem $full -Recurse -File | Where-Object {
        $exts -contains $_.Extension.ToLower() -and
        $_.FullName -notmatch '\\(build|\.dart_tool|\.gradle|ephemeral|node_modules)\\'
      } | ForEach-Object {
        $rel = $_.FullName.Substring($root.Length).TrimStart('\','/')
        [void]$sb.AppendLine("=== FILE: $rel ===")
        [void]$sb.AppendLine([System.IO.File]::ReadAllText($_.FullName, $utf8))
      }
    }
  }
  [System.IO.File]::WriteAllText($out, $sb.ToString(), $utf8)
  Get-Item $out | Select-Object Name, Length
}

Export-Utf8Bundle "rest_android_config.txt" @("android\app\build.gradle", "android\app\build.gradle.kts", "android\app\src\main\AndroidManifest.xml", "android\app\src\main\kotlin", "android\app\src\main\java") @(".gradle", ".kts", ".xml", ".kt", ".java")
Export-Utf8Bundle "rest_scripts_docs.txt" @("tools", "later", "analysis_options.yaml", "README.md") @(".js", ".ts", ".json", ".rules", ".yaml", ".yml", ".md", ".txt")
