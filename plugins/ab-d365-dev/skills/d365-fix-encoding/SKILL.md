---
name: d365-fix-encoding
description: Check and fix the encoding of D365 Finance & Operations metadata files (CRLF line endings, UTF-8 without BOM). Use whenever the user reports D365 / X++ XML files failing to open in Visual Studio, metadata parsing errors, files silently ignored by the D365 toolchain, or LF / Unix line endings on AxTable / AxForm / AxClass / other D365 metadata or label files. Also use when finishing newly written D365 XML or label files, or when a pre-commit hook or pipeline step blocks on encoding.
---

# D365 F&O: Fix File Encoding (CRLF, UTF-8 without BOM)

You are helping fix file encoding in D365 Finance & Operations. Broken encoding makes files unreadable by Visual Studio and the D365 tooling.

## The rule

**Every D365 F&O metadata file must be UTF-8 without a byte-order mark, with CRLF line endings (`\r\n`).** That covers every `Ax<Type>\<name>.xml` file (AxClass, AxTable, AxForm, AxEnum, AxEdt, AxDataEntityView, menu items, menus, security objects, AxLabelFile, AxQuery, AxView, AxTile, AxResource and their `…Extension` folders) and the label files in `AxLabelFile\LabelResources\<lang>\*.label.txt`.

Files with LF-only line endings:
- fail to open correctly in Visual Studio
- cause metadata parsing errors
- give "file not found" or corruption errors during the build
- are silently ignored by the D365 toolchain

It usually happens because:
- an AI agent's file-writing tool wrote LF (many do by default)
- files came from a Unix or Mac system
- git line-ending settings converted them
- an editor is set to Unix line endings

## Step 1: use the repo's script if it has one

Look for `tools/Test-D365Encoding.ps1` in the repo (Alta Beacon repos have it). It checks every metadata XML and label file and reports the failures; `-Fix` repairs them.

```powershell
# Check the whole Metadata folder (the default)
powershell -ExecutionPolicy Bypass -File tools/Test-D365Encoding.ps1

# Fix specific files or a folder
powershell -ExecutionPolicy Bypass -File tools/Test-D365Encoding.ps1 -Fix -Path <file or folder> [<file or folder> ...]

# Check only what is staged for commit (what the pre-commit hook runs)
powershell -ExecutionPolicy Bypass -File tools/Test-D365Encoding.ps1 -Staged
```

It exits 1 when a file fails. Files that aren't valid UTF-8 (for example UTF-16) can't be fixed automatically; it reports them, and they need converting by hand.

If the repo has the script, also check that its git hook is on: `git config core.hooksPath` should print `tools/git-hooks`. If it doesn't, tell the user the hook is off and how to turn it on (`git config core.hooksPath tools/git-hooks`).

## Step 2: if the repo has no script, fix the files directly

Get the model folder from the project instructions (`AGENTS.md` → Environment; older repos keep it in `CLAUDE.md`).

**One file:**

```powershell
$filePath = "<model folder>\AxClass\MyClass.xml"
$content = [System.IO.File]::ReadAllText($filePath)
$content = $content.Replace("`r`n", "`n").Replace("`n", "`r`n")
[System.IO.File]::WriteAllText($filePath, $content, [System.Text.UTF8Encoding]::new($false))
```

This turns every line ending into LF first (so mixed endings are handled) and then into CRLF, and writes UTF-8 without a BOM. `ReadAllText` drops a UTF-8 BOM on reading, so the rewrite also removes it.

**A whole model folder:**

```powershell
$modelPath = "<model folder>"
Get-ChildItem -Path $modelPath -Recurse -Include "*.xml", "*.label.txt" |
    Where-Object { $_.FullName -match '[\\/]Ax[A-Z][A-Za-z]+[\\/]' } |
    ForEach-Object {
        $content = [System.IO.File]::ReadAllText($_.FullName)
        $fixed = $content.Replace("`r`n", "`n").Replace("`n", "`r`n")
        if ($fixed -ne $content) {
            [System.IO.File]::WriteAllText($_.FullName, $fixed, [System.Text.UTF8Encoding]::new($false))
            Write-Host "Fixed: $($_.FullName)"
        }
    }
```

**Check without fixing:**

```powershell
Get-ChildItem -Path "<model folder>" -Recurse -Include "*.xml", "*.label.txt" | ForEach-Object {
    $bytes = [System.IO.File]::ReadAllBytes($_.FullName)
    $text = [System.Text.Encoding]::UTF8.GetString($bytes)
    $bom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
    $lfOnly = [regex]::IsMatch($text, '(?<!\r)\n')
    if ($bom -or $lfOnly) { Write-Host "BAD ($(if ($bom) {'BOM '})$(if ($lfOnly) {'LF'})): $($_.FullName)" }
}
```

## Preventing the problem

- **After writing or editing metadata files, run the check** (step 1 or 2) on the files you wrote. Don't rely on an agent-specific hook to do it: some agent tools have one, others don't.
- **Git:** a `.gitattributes` in the repo keeps checkouts right on every machine:

  ```
  Metadata/**/*.xml text eol=crlf
  Metadata/**/*.label.txt text eol=crlf
  ```

  This only fixes checkouts. A file written with LF and committed straight away is caught by the pre-commit hook or the pipeline step, not by `.gitattributes`.

## Symptoms of encoding problems

1. "Could not find file" errors when the file clearly exists
2. "Root element is missing" XML errors
3. Files appear empty or corrupted in Visual Studio
4. Build errors pointing at specific XML files
5. Metadata not recognized (forms or tables not found)
6. Feature Management class not appearing (MEF discovery fails)
7. Labels showing as raw `@LabelFile:key` after a build

## Recovery after building with broken files

1. Fix the files (step 1 or 2).
2. Optionally delete the model's `XppMetadata` folder (compiled output, regenerated by the build; never restore source from it).
3. Do a full rebuild of the model, not an incremental one.
4. Deploy to the environment (UDE), or restart IIS (`iisreset`) on a classic dev VM.

## Checklist

- [ ] Every new or edited XML and label file passes the check
- [ ] The git hook is on, if the repo has one
- [ ] Files open correctly in Visual Studio
- [ ] The build succeeds without metadata errors
