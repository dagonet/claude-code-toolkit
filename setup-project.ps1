#Requires -Version 5.1
<#
.SYNOPSIS
    Sets up a new project with Claude Code configuration from a template variant.

.DESCRIPTION
    Copies template files (CLAUDE.md, AGENT_TEAM.md, PROJECT_CONTEXT.md,
    PROJECT_STATE.md, VERIFICATION_PLAYBOOK.md, .claude/, .editorconfig, .gitattributes, gitignore)
    to a target project directory and replaces {{PLACEHOLDER}} tokens with provided values.

    Command flags apply to every variant and always win over a variant-derived default:
    -BuildCmd, -TestCmd, -FormatCmd, -LintCmd, -GateCmd, -WorktreeBase, -LogPath, -DefaultBranch.
    -WrapExistingClaudeMd keeps an existing CLAUDE.md by moving its full content into
    .claude/project-instructions.md instead of skipping the file (v4.1: CLAUDE.md carries
    no PROJECT-CUSTOM region any more -- see docs/plans/2026-09-18-v4.1-design.md sect 1-2).

.EXAMPLE
    .\setup-project.ps1 -Variant general -ProjectName "MyProject" -RepoUrl "https://github.com/user/myproject"

.EXAMPLE
    .\setup-project.ps1 -Variant dotnet -ProjectName "MyApi" -SolutionFile "MyApi.sln" -RepoUrl "https://github.com/user/myapi"

.EXAMPLE
    .\setup-project.ps1 -Variant dotnet-maui -ProjectName "MyApp" -SolutionFile "MyApp.sln" -DbPath "c:\Users\Me\AppData\Local\MyApp\Data" -DbFilename "myapp.db" -DryRun

.EXAMPLE
    .\setup-project.ps1 -Variant java -ProjectName "MyService" -BuildTool gradle -JavaVersion 21 -RepoUrl "https://github.com/user/myservice"

.EXAMPLE
    .\setup-project.ps1 -Variant python -ProjectName "MyApp" -PackageManager poetry -PythonVersion 3.12 -RepoUrl "https://github.com/user/myapp"
#>

param(
    [Parameter(Mandatory)]
    [ValidateSet("general", "dotnet", "dotnet-maui", "rust-tauri", "java", "python")]
    [string]$Variant,

    [Parameter(Mandatory)]
    [string]$ProjectName,

    [string]$TargetPath = ".",

    [string]$RepoUrl,
    [string]$SolutionFile,
    [string]$DbPath,
    [string]$DbFilename,
    [string]$TechStack,
    # Default, not a constant: -WorktreeBase still wins. Both `if ($WorktreeBase)`
    # sites below (the replacement map and the sync manifest) therefore fire for a
    # default bootstrap. v4.1.2 (spec §4): the default is OUTSIDE the repo,
    # <toplevel>/../.worktrees/<project name>, anchored to the repo root (never
    # the cwd), composed below from $WorktreeBaseParent (not a param -- mirrors
    # setup-project.sh's WORKTREE_BASE_PARENT, a fixed default with no CLI flag
    # of its own). Claude Code's own EnterWorktree ignores this key entirely
    # (always <repo>/.claude/worktrees/, no setting), which is why every variant
    # gitignore keeps ignoring that path.
    [string]$WorktreeBase = "",
    [string]$LogPath,
    [string]$MauiProject,
    [string]$TestProject,

    [ValidateSet("maven", "gradle", "")]
    [string]$BuildTool,
    [string]$JavaVersion,

    [ValidateSet("pip", "poetry", "uv", "")]
    [string]$PackageManager,
    [string]$PythonVersion,

    [string]$McpDevServersPath,
    [string]$SqliteDbPath,

    [string]$BuildCmd,
    [string]$TestCmd,
    [string]$FormatCmd,
    [string]$LintCmd,
    [string]$GateCmd,
    [string]$DefaultBranch,

    [switch]$WrapExistingClaudeMd,
    [switch]$Force,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$CallerCwd = (Get-Location).Path

# v4.1.2 (spec §4): the PARENT literal below is what
# verify-template-consistency.sh check 26b reads as authoritative on the sh
# side (setup-project.sh's WORKTREE_BASE_PARENT); this line is checked
# against it. Not a param -- setup-project.sh exposes no
# --worktree-base-parent flag either, only --worktree-base.
$WorktreeBaseParent = "../.worktrees"

# --- Resolve paths ---
$TemplateDir = Join-Path (Join-Path $PSScriptRoot "templates") $Variant
$resolved = Resolve-Path -Path $TargetPath -ErrorAction SilentlyContinue
if ($resolved) {
    $TargetDir = $resolved.Path
}
else {
    $TargetDir = [System.IO.Path]::GetFullPath($TargetPath)
}

if ([IO.Path]::GetFullPath($TargetDir).TrimEnd('\', '/') -eq [IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\', '/')) {
    Write-Host "Error: the target is the toolkit itself. Name the project's folder with -TargetPath. Nothing was changed." -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $TemplateDir)) {
    Write-Error "Template variant '$Variant' not found at: $TemplateDir"
    return
}

# --- Validate variant-specific parameters ---
$warnings = @()

if ($Variant -in @("dotnet", "dotnet-maui") -and -not $SolutionFile) {
    $warnings += "SolutionFile not provided - {{SOLUTION_FILE}}, {{BUILD_COMMAND}} placeholders will remain"
}

if ($Variant -eq "dotnet-maui") {
    if (-not $DbPath) {
        $warnings += "DbPath not provided - {{DB_DIRECTORY}}, {{DB_PATH}} placeholders will remain"
    }
    if (-not $DbFilename) {
        $warnings += "DbFilename not provided - {{DB_FILENAME}} placeholders will remain"
    }
}

if ($Variant -eq "java") {
    if ($BuildTool -and $BuildTool -notin @("maven", "gradle")) {
        Write-Error "BuildTool must be 'maven' or 'gradle', got: $BuildTool"
        return
    }
}

if ($Variant -eq "python") {
    if ($PackageManager -and $PackageManager -notin @("pip", "poetry", "uv")) {
        Write-Error "PackageManager must be 'pip', 'poetry', or 'uv', got: $PackageManager"
        return
    }
}

if ($Force -and $WrapExistingClaudeMd) {
    Write-Error "-Force and -WrapExistingClaudeMd conflict -- -Force overwrites an existing CLAUDE.md, -WrapExistingClaudeMd preserves its content by moving it into .claude/project-instructions.md. Pass one or the other."
    return
}

# --- Default branch: explicit flag, else detected from the target repo, else main ---
#
# The value lands in PROJECT_CONTEXT.md and is read back by the branch-protection
# hooks, so refuse anything that is not a plain ref name.
if ($DefaultBranch) {
    if ($DefaultBranch -notmatch '^[A-Za-z0-9._/-]+$' -or $DefaultBranch.StartsWith('-') -or $DefaultBranch.Contains('..')) {
        Write-Error "DefaultBranch must be a plain ref name (letters, digits, . _ / -), got: $DefaultBranch"
        return
    }
}
else {
    # Detect only when the TARGET ITSELF is a repo root: git walks up, so a target
    # inside someone else's checkout would otherwise inherit that repo's branch.
    #
    # $ErrorActionPreference is 'Stop' for this script, which turns ANY stderr output
    # from a native command into a terminating error -- and git writes to stderr for
    # a missing directory or an unset origin/HEAD, both of which are normal here.
    $detected = ""
    if (Test-Path $TargetDir) {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $toplevel = (& git -C $TargetDir rev-parse --show-toplevel 2>$null)
            if ($LASTEXITCODE -eq 0 -and $toplevel) {
                $sameRepo = ([System.IO.Path]::GetFullPath($toplevel).TrimEnd('\', '/') -eq
                             [System.IO.Path]::GetFullPath($TargetDir).TrimEnd('\', '/'))
                if ($sameRepo) {
                    # Prefer the remote's default branch: the branch that happens to be
                    # checked out during bootstrap is often a feature branch, and this
                    # value is what PROJECT_CONTEXT.md declares PROTECTED.
                    $remoteHead = (& git -C $TargetDir symbolic-ref refs/remotes/origin/HEAD 2>$null)
                    if ($LASTEXITCODE -eq 0 -and $remoteHead -and $remoteHead.StartsWith("refs/remotes/origin/")) {
                        $detected = $remoteHead.Substring("refs/remotes/origin/".Length)
                    }
                    else {
                        $current = (& git -C $TargetDir symbolic-ref --short HEAD 2>$null)
                        if ($LASTEXITCODE -eq 0) { $detected = $current }
                    }
                }
            }
        }
        finally { $ErrorActionPreference = $prevEap }
    }
    if ($detected) {
        $DefaultBranch = $detected
        Write-Host "Detected default branch: $DefaultBranch (override with -DefaultBranch)"
    }
    else {
        $DefaultBranch = "main"
    }
}

# --- Resolve relative MCP path flags against caller CWD ---
function Resolve-CallerPath {
    param([string]$Path)
    if (-not $Path) { return $Path }
    if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
    return (Join-Path $CallerCwd $Path)
}
if ($McpDevServersPath) { $McpDevServersPath = Resolve-CallerPath $McpDevServersPath }
if ($SqliteDbPath)      { $SqliteDbPath      = Resolve-CallerPath $SqliteDbPath }

# v6.1: the .NET and Rust servers are plugins now; the old flag is accepted and ignored.
if ($McpDevServersPath) {
    $warnings += "--mcp-dev-servers-path is ignored since v6.1: the .NET and Rust servers are plugins now"
}

# --- v4.0: resolve the toolkit's OWN template-sync exe (ruling R2) ---------
# The template-sync server ships from THIS checkout, so unlike dotnet-tools /
# rust-tools above it needs no -McpDevServersPath flag -- the path is
# $PSScriptRoot\server\.venv\.... Register it only if its exe exists,
# installing it first when server\install.ps1 is present and the exe is not. A
# tree without server\ (the bootstrap fixture's no-.git copy, or a partial
# checkout) gets a WARNING and no registration: a registration that points at
# nothing is the failure the release sequencing exists to prevent.
#
# Test-Path here IS already a check in the CONSUMER's namespace -- this
# process is itself the Win32 process that will read the registration back out
# of ~/.claude.json -- unlike setup-project.sh's `[[ -x ]]`, which has to
# round-trip through cygpath to prove the same thing about a path bash
# resolved in its own (MSYS) namespace.
$tsExe = $null
foreach ($cand in @(
    (Join-Path $PSScriptRoot "server\.venv\Scripts\mcp-template-sync-tools.exe"),
    (Join-Path $PSScriptRoot "server\.venv\bin\mcp-template-sync-tools")
)) {
    if (Test-Path $cand) { $tsExe = $cand; break }
}
$tsInstallScript = Join-Path $PSScriptRoot "server\install.ps1"
$tsInstallError = $null
if (-not $tsExe -and (Test-Path $tsInstallScript)) {
    try {
        $tsExe = & $tsInstallScript
    }
    catch {
        # install.ps1 failed -- name the reason and point at the direct
        # invocation rather than swallowing it into a bare "not found" warning.
        $tsInstallError = $_.Exception.Message
        $tsExe = $null
    }
}
$tsRegister = $false
if ($tsExe -and (Test-Path $tsExe)) { $tsRegister = $true }
if (-not $tsRegister) {
    if ($tsInstallError) {
        $warnings += "template-sync-tools not registered: server/install.ps1 failed - $tsInstallError - run '.\server\install.ps1' in the toolkit checkout by hand to see the error, then re-run setup or add the entry to ~/.claude.json manually"
    }
    else {
        $warnings += "template-sync-tools not registered: no exe under server\.venv and no server\install.ps1 to create one - run '.\server\install.ps1' in the toolkit checkout, then re-run setup or add the entry by hand"
    }
}

# --- Build placeholder replacement map ---
$replacements = @{}

# Variant-derived default: never overwrites a value an explicit flag already set.
# (A plain hashtable assignment is last-write-wins, which would silently invert the
# precedence against setup-project.sh, where the first substitution wins.)
function Add-Derived {
    param([string]$Key, [string]$Value)
    if (-not $replacements.ContainsKey($Key)) { $replacements[$Key] = $Value }
}

# Always replaced
$replacements['{{PROJECT_NAME}}'] = $ProjectName
$replacements['{{PROJECT_NAME_LOWER}}'] = $ProjectName.ToLower()
$replacements['{{DEFAULT_BRANCH}}'] = $DefaultBranch

# --- Protected branches: bootstrap is the only layer that KNOWS the trunk ---
#
# The template ships the safe literal `- **Protected branches**: main master`.
# Until v2.2.1 it shipped a placeholder, which NOTHING substitutes on a
# /sync-template apply -- so a `develop` repo received a line that read as
# configured, silently resolved to `main master`, and had its trunk unprotected.
# No placeholder is reintroduced: the static default is right for the common
# case, and setup -- which resolved the branch above -- rewrites the line when
# that default would not cover it.
$protectedDefault = 'main master'
$protectedBranches = $protectedDefault
if ($protectedDefault.Split(' ') -notcontains $DefaultBranch) {
    $protectedBranches = $DefaultBranch
}

function Set-ProtectedBranches {
    param([string]$Text)
    if ($protectedBranches -eq $protectedDefault) { return $Text }
    return [regex]::Replace($Text, '(?m)^- \*\*Protected branches\*\*:.*$',
                            "- **Protected branches**: $protectedBranches")
}

# Set-DerivedDefaults (v4.0.1, item 5) -- twin of setup-project.sh's
# set_derived_defaults. The template ships `- **Gate-checked branches**:
# none` and `- **Post-edit build**: none` as LITERAL text now (no
# `{{...}}` token), so a plain hashtable substitution has nothing left to
# match for these two keys once the template default equals a manual
# bootstrap's own answer. $replacements is populated by Add-Derived calls
# further down the script by the time this runs (called from the file
# rendering paths below, same as Set-ProtectedBranches), so a direct
# lookup is enough -- no parallel-array search needed the way bash needs one.
function Set-DerivedDefaults {
    param([string]$Text)
    $gcb = $replacements['{{GATE_CHECKED_BRANCHES}}']
    $pob = $replacements['{{POST_EDIT_BUILD}}']
    if ($gcb -and $gcb -ne 'none') {
        $Text = [regex]::Replace($Text, '(?m)^- \*\*Gate-checked [Bb]ranches\*\*:.*$',
                                 "- **Gate-checked branches**: $gcb")
    }
    if ($pob -and $pob -ne 'none') {
        $Text = [regex]::Replace($Text, '(?m)^- \*\*Post-edit build\*\*:.*$',
                                 "- **Post-edit build**: $pob")
    }
    return $Text
}

# Explicit command flags -- set before any variant-derived default so they win
if ($BuildCmd)  { $replacements['{{BUILD_COMMAND}}']  = $BuildCmd }
if ($TestCmd)   { $replacements['{{TEST_COMMAND}}']   = $TestCmd }
if ($FormatCmd) { $replacements['{{FORMAT_COMMAND}}'] = $FormatCmd }
if ($LintCmd)   { $replacements['{{LINT_COMMAND}}']   = $LintCmd }
if ($GateCmd)   { $replacements['{{GATE_COMMAND}}']   = $GateCmd }

# Replaced if provided
if ($RepoUrl)       { $replacements['{{REPO_URL}}']       = $RepoUrl }
if ($SolutionFile)  { $replacements['{{SOLUTION_FILE}}']  = $SolutionFile }
if ($TechStack)     { $replacements['{{TECH_STACK}}']     = $TechStack }
# v4.1.2 (spec §4): compose the same default setup-project.sh composes --
# <toplevel>/../.worktrees/<project name>, resolved against $TargetDir (this
# script does not `git init` the target either, so $TargetDir IS the
# toplevel this bootstrap knows). [IO.Path]::GetFullPath, not Resolve-Path:
# under $ErrorActionPreference = "Stop", Resolve-Path throws when the parent
# does not exist yet (a fresh -TargetPath whose own directory is not created
# until far below, at the New-Item call) -- GetFullPath needs no existing path.
if (-not $WorktreeBase) {
    $wtbParentStripped = $WorktreeBaseParent -replace '^\.\./', ''
    $wtbTop = [System.IO.Path]::GetFullPath((Join-Path $TargetDir ".."))
    # Fix round 1: mirrors the guard on the .sh side -- GetFullPath is pure
    # lexical resolution and does not itself throw on a nonexistent path, but
    # refuse anyway rather than let an unexpectedly empty/null $wtbTop compose
    # a root-level `/../.worktrees/<project>`.
    if (-not $wtbTop) {
        Write-Error "setup-project: cannot resolve the worktree parent for $TargetDir"
        return
    }
    $WorktreeBase = ((Join-Path $wtbTop (Join-Path $wtbParentStripped $ProjectName)) -replace '\\', '/')
}
if ($WorktreeBase)  { $replacements['{{WORKTREE_BASE}}']  = $WorktreeBase }
# v4.0.2 item 4: defaults to `none`, not left as the literal `{{LOG_PATH}}`
# token -- PS 5.1 has no ternary, so this is an explicit if/else.
if ($LogPath) { $replacements['{{LOG_PATH}}'] = $LogPath } else { $replacements['{{LOG_PATH}}'] = 'none' }
if ($MauiProject)   { $replacements['{{MAUI_PROJECT}}']   = $MauiProject }
if ($TestProject)   { $replacements['{{TEST_PROJECT}}']   = $TestProject }
if ($DbPath)        { $replacements['{{DB_DIRECTORY}}']   = $DbPath }
if ($DbFilename)    { $replacements['{{DB_FILENAME}}']    = $DbFilename }

# Auto-derived: full DB path
if ($DbPath -and $DbFilename) {
    $replacements['{{DB_PATH}}'] = Join-Path $DbPath $DbFilename
}

# Auto-derived: build/test commands for dotnet variants
if ($Variant -in @("dotnet", "dotnet-maui") -and $SolutionFile) {
    Add-Derived '{{BUILD_COMMAND}}' "dotnet build $SolutionFile"
    Add-Derived '{{TEST_COMMAND}}' "dotnet test"
}

# Auto-derived: build/test commands for rust-tauri variant
if ($Variant -eq "rust-tauri") {
    if (-not $TechStack) {
        $replacements['{{TECH_STACK}}'] = "Tauri v2, Rust, TypeScript, SolidJS, SQLite"
    }
    # v7.0.0: the default Gate carries the format check (as python and java do); the dotnet and dotnet-maui
    # templates already ship theirs (`dotnet format ... --verify-no-changes`). Backend-only.
    Add-Derived '{{GATE_COMMAND}}' "cargo fmt --manifest-path src-tauri/Cargo.toml --check && cargo test --manifest-path src-tauri/Cargo.toml"
}

# Auto-derived: Python variant placeholders
if ($Variant -eq "python") {
    $pyPkgMgr = if ($PackageManager) { $PackageManager } else { "pip" }
    $pyVersion = if ($PythonVersion) { $PythonVersion } else { "3.12" }
    $replacements['{{PYTHON_VERSION}}'] = $pyVersion

    if ($pyPkgMgr -eq "poetry") {
        Add-Derived '{{BUILD_COMMAND}}' "poetry run pytest"
        Add-Derived '{{TEST_COMMAND}}' "poetry run pytest"
        Add-Derived '{{FORMAT_COMMAND}}' "poetry run ruff format ."
        Add-Derived '{{LINT_COMMAND}}' "poetry run ruff check ."
        Add-Derived '{{GATE_COMMAND}}' "poetry run ruff format --check . && poetry run ruff check . && poetry run pytest"
        if (-not $TechStack) {
            $replacements['{{TECH_STACK}}'] = "Python $pyVersion, Poetry"
        }
    }
    elseif ($pyPkgMgr -eq "uv") {
        Add-Derived '{{BUILD_COMMAND}}' "uv run pytest"
        Add-Derived '{{TEST_COMMAND}}' "uv run pytest"
        Add-Derived '{{FORMAT_COMMAND}}' "uv run ruff format ."
        Add-Derived '{{LINT_COMMAND}}' "uv run ruff check ."
        Add-Derived '{{GATE_COMMAND}}' "uv run ruff format --check . && uv run ruff check . && uv run pytest"
        if (-not $TechStack) {
            $replacements['{{TECH_STACK}}'] = "Python $pyVersion, uv"
        }
    }
    else {
        Add-Derived '{{BUILD_COMMAND}}' "python -m pytest"
        Add-Derived '{{TEST_COMMAND}}' "python -m pytest"
        Add-Derived '{{FORMAT_COMMAND}}' "ruff format ."
        Add-Derived '{{LINT_COMMAND}}' "ruff check ."
        Add-Derived '{{GATE_COMMAND}}' "ruff format --check . && ruff check . && python -m pytest"
        if (-not $TechStack) {
            $replacements['{{TECH_STACK}}'] = "Python $pyVersion, pip"
        }
    }
}

# Auto-derived: Java variant placeholders
if ($Variant -eq "java") {
    $javaBuildTool = if ($BuildTool) { $BuildTool } else { "maven" }
    $javaVersion = if ($JavaVersion) { $JavaVersion } else { "21" }
    $replacements['{{JAVA_VERSION}}'] = $javaVersion

    if ($javaBuildTool -eq "gradle") {
        Add-Derived '{{BUILD_COMMAND}}' "./gradlew build"
        Add-Derived '{{TEST_COMMAND}}' "./gradlew test"
        Add-Derived '{{FORMAT_COMMAND}}' "./gradlew spotlessApply"
        Add-Derived '{{LINT_COMMAND}}' "./gradlew spotlessCheck"
        Add-Derived '{{GATE_COMMAND}}' "./gradlew spotlessCheck build"
        if (-not $TechStack) {
            $replacements['{{TECH_STACK}}'] = "Java $javaVersion, Spring Boot, Gradle"
        }
    }
    else {
        Add-Derived '{{BUILD_COMMAND}}' "mvn clean verify"
        Add-Derived '{{TEST_COMMAND}}' "mvn test"
        Add-Derived '{{FORMAT_COMMAND}}' "mvn spotless:apply"
        Add-Derived '{{LINT_COMMAND}}' "mvn spotless:check"
        Add-Derived '{{GATE_COMMAND}}' "mvn spotless:check clean verify"
        if (-not $TechStack) {
            $replacements['{{TECH_STACK}}'] = "Java $javaVersion, Spring Boot, Maven"
        }
    }
}

# Auto-derived: post-edit build (plugins/cct-guards/hooks/post-edit-build.sh, if cct-guards is installed; PostToolUse Edit|Write).
# Only the dotnet variants build after every edit; the rest declare `none`.
if ($Variant -eq "dotnet" -or $Variant -eq "dotnet-maui") {
    Add-Derived '{{POST_EDIT_BUILD}}' "dotnet build --no-restore -v q"
}
else {
    Add-Derived '{{POST_EDIT_BUILD}}' "none"
}

# Auto-derived: gate-checked branches (hooks/gate-before-merge.sh companion
# spec). No variant declares one at bootstrap time -- a consumer opts in later
# by naming a glob on the PROJECT_CONTEXT.md line themselves.
Add-Derived '{{GATE_CHECKED_BRANCHES}}' "none"

# --- BOM-less UTF-8 writer. PS 5.1's `-Encoding UTF8` always writes a BOM;
# the sync skill's `json.load(encoding="utf-8")` on the manifest raises
# `JSONDecodeError: Unexpected UTF-8 BOM` on a ps1-bootstrapped consumer.
function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $enc)
}

# --- SHA-256 hash function ---
function Get-ContentHash {
    param([string]$Content)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Content)
    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    $hash = $sha256.ComputeHash($bytes)
    return ([BitConverter]::ToString($hash) -replace '-', '').ToLower()
}

# --- Build project-level .mcp.json content (returns $null if no entries apply) ---
function Build-ProjectMcpJson {
    $mcpServers = [ordered]@{}

    if ($Variant -in @("dotnet-maui", "rust-tauri")) {
        $mcpServers['windows-mcp'] = [ordered]@{
            command = "uvx"
            args    = @("windows-mcp")
        }
    }
    if ($SqliteDbPath) {
        $mcpServers['sqlite'] = [ordered]@{
            command = "uvx"
            args    = @("mcp-server-sqlite", "--db-path", $SqliteDbPath)
        }
    }

    if ($mcpServers.Count -eq 0) { return $null }

    $wrapper = [ordered]@{ mcpServers = $mcpServers }
    return ($wrapper | ConvertTo-Json -Depth 6)
}

# --- Collect files to copy ---
function Get-TemplateFiles {
    param([string]$Source)
    $files = @()

    # Top-level markdown and config files
    foreach ($name in @("CLAUDE.md", "AGENT_TEAM.md", "PROJECT_CONTEXT.md", "PROJECT_STATE.md", "VERIFICATION_PLAYBOOK.md")) {
        $path = Join-Path $Source $name
        if (Test-Path $path) {
            $files += @{ Source = $path; RelPath = $name; IsGitignore = $false }
        }
    }

    # Code style config files (variant-specific)
    foreach ($styleFile in @(".editorconfig", "rustfmt.toml", ".prettierrc", ".gitattributes")) {
        $stylePath = Join-Path $Source $styleFile
        if (Test-Path $stylePath) {
            $files += @{ Source = $stylePath; RelPath = $styleFile; IsGitignore = $false }
        }
    }

    # gitignore (special handling - copied as .gitignore, appended if exists)
    $gitignore = Join-Path $Source "gitignore"
    if (Test-Path $gitignore) {
        $files += @{ Source = $gitignore; RelPath = ".gitignore"; IsGitignore = $true }
    }

    # .claude/ directory (recursive)
    $claudeDir = Join-Path $Source ".claude"
    if (Test-Path $claudeDir) {
        Get-ChildItem -Path $claudeDir -Recurse -File | ForEach-Object {
            $relPath = $_.FullName.Substring($Source.Length).TrimStart('\', '/')
            $files += @{ Source = $_.FullName; RelPath = $relPath; IsGitignore = $false }
        }
    }

    # Shared hook scripts (from repo root, not template-specific). v5.0 (spec section 3.4):
    # every other hook runs from the cct plugin; the project keeps only the native pre-push
    # hook and the two libs it sources (git-cmd.sh sources json.sh), because git runs it
    # outside Claude Code and needs a stable path in the clone.
    foreach ($relPath in @("hooks/git-pre-push.sh", "hooks/lib/git-cmd.sh", "hooks/lib/json.sh")) {
        $hookFile = Join-Path $PSScriptRoot $relPath
        if (Test-Path -LiteralPath $hookFile -PathType Leaf) {
            $files += @{ Source = (Get-Item -LiteralPath $hookFile).FullName; RelPath = $relPath; IsGitignore = $false }
        }
    }

    return $files
}

$templateFiles = Get-TemplateFiles -Source $TemplateDir

# --- Classify every collected file against templates/ownership.json --------
# Same TEMPLATE-relative contract as the .sh classifier call: feed "gitignore"
# for the renamed .gitignore entry, not ".gitignore" -- the rule is
# `^gitignore$`. Prefer node (already required by the hooks) and fall back to
# a PowerShell glob matcher only when node is unavailable, recording that
# fallback in the manifest so it is never silent.
function Get-OwnershipClassifyName {
    param($File)
    if ($File.IsGitignore) { return "gitignore" }
    return ($File.RelPath -replace '\\', '/')
}

function Invoke-PowerShellOwnershipFallback {
    param([string[]]$Names, [string]$TablePath)
    $table = Get-Content -Path $TablePath -Raw | ConvertFrom-Json
    $specialChars = '.+?^$(){}|[]\'
    $compiled = @()
    foreach ($rule in $table.rules) {
        $pattern = $rule.pattern
        $re = "^"
        $i = 0
        while ($i -lt $pattern.Length) {
            $c = $pattern[$i]
            if ($c -eq '*' -and ($i + 1) -lt $pattern.Length -and $pattern[$i + 1] -eq '*') {
                $re += ".*"
                $i++
                if (($i + 1) -lt $pattern.Length -and $pattern[$i + 1] -eq '/') { $i++ }
            }
            elseif ($c -eq '*') { $re += "[^/]*" }
            elseif ($specialChars.IndexOf($c) -ge 0) { $re += "\" + $c }
            else { $re += $c }
            $i++
        }
        $re += "$"
        $compiled += [PSCustomObject]@{ Regex = [regex]$re; Rule = $rule }
    }
    $result = @{}
    foreach ($name in $Names) {
        $hit = $compiled | Where-Object { $_.Regex.IsMatch($name) } | Select-Object -First 1
        if ($hit) {
            $target = if ($hit.Rule.PSObject.Properties.Match('target').Count -gt 0) { $hit.Rule.target } else { "-" }
            $result[$name] = @{ ownership = $hit.Rule.ownership; target = $target }
        }
        else {
            $result[$name] = @{ ownership = "UNCLASSIFIED"; target = "-" }
        }
    }
    return $result
}

$classifyNames = $templateFiles | ForEach-Object { Get-OwnershipClassifyName $_ } | Select-Object -Unique
$ownershipTablePath = Join-Path $PSScriptRoot "templates/ownership.json"
$script:classifierFallback = $false
$classResult = @{}
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if ($nodeCmd -and $classifyNames.Count -gt 0) {
    $classifyScript = Join-Path $PSScriptRoot "scripts/lib/ownership-classify.mjs"
    $output = & node $classifyScript $ownershipTablePath @classifyNames
    foreach ($line in $output) {
        $parts = $line -split "`t"
        $classResult[$parts[0]] = @{ ownership = $parts[1]; target = $parts[2] }
    }
}
elseif ($classifyNames.Count -gt 0) {
    $classResult = Invoke-PowerShellOwnershipFallback -Names $classifyNames -TablePath $ownershipTablePath
    $script:classifierFallback = $true
}

# Manifest key + ownership class for template file $File, from the
# classification above. Returns $null when the classifier did not match
# (no ownership rule; surfaced as unclassified_template_files server-side),
# which the caller uses to leave the file out of the manifest entirely.
function Get-ManifestKeyAndOwnership {
    param($File)
    $cname = Get-OwnershipClassifyName $File
    $entry = $classResult[$cname]
    if (-not $entry -or ($entry.ownership -ne "template" -and $entry.ownership -ne "once")) {
        return $null
    }
    $key = if ($entry.target -and $entry.target -ne "-") { $entry.target } else { ($File.RelPath -replace '\\', '/') }
    return @{ Key = $key; Ownership = $entry.ownership }
}

# --- Move an existing CLAUDE.md's content into the instructions seed ---
#
# v4.1: CLAUDE.md is a template-class file with NO PROJECT-CUSTOM region to
# splice into any more (docs/plans/2026-09-18-v4.1-design.md sect 1-2) --
# claude_md_identical requires the consumer's CLAUDE.md to be byte-identical
# to the rendered template, so nothing can be wrapped inside it. Without
# -WrapExistingClaudeMd an existing CLAUDE.md is skipped outright, so a
# consumer whose file is all hard rules gets none of the template. Wrapping
# now keeps every one of their rules by moving the file's full prior content
# into .claude/project-instructions.md (the once-class file CLAUDE.md's own
# `@` line imports) instead of splicing it back into CLAUDE.md itself.
function Add-ExistingClaudeMd {
    param([string]$Rendered, [string]$Body)
    return $Rendered + "`n<!-- Moved here from the previous CLAUDE.md by -WrapExistingClaudeMd -->`n`n" + $Body.TrimEnd("`r", "`n") + "`n"
}

# True when this file is an existing CLAUDE.md that -WrapExistingClaudeMd
# applies to -- it is overwritten with the plain template instead of being
# skipped, on the strength of Test-ShouldMigrateClaudeMdIntoInstructions below
# actually moving its content somewhere first.
function Test-ShouldWrapClaudeMd {
    param([string]$RelPath)
    if ($RelPath -ne "CLAUDE.md") { return $false }
    if (-not $WrapExistingClaudeMd) { return $false }
    if ($Force) { return $false }
    $existing = Join-Path $TargetDir "CLAUDE.md"
    return (Test-Path $existing)
}

# True when this file is the instructions seed AND there is a pre-existing
# CLAUDE.md whose content -WrapExistingClaudeMd is moving into it. Once the
# seed exists on disk this is false on every later run -- the seed is
# once-class (never overwritten), so a second wrap must not re-merge into it;
# the file's OWN generic "exists, skip unless -Force" handling already
# protects it, this guard only decides whether THIS run's write is a plain
# seed or a seed-plus-migrated-content write.
function Test-ShouldMigrateClaudeMdIntoInstructions {
    param([string]$RelPath)
    if ($RelPath -ne ".claude/project-instructions.md" -and $RelPath -ne ".claude\project-instructions.md") { return $false }
    if (-not $WrapExistingClaudeMd) { return $false }
    if ($Force) { return $false }
    if (-not (Test-Path (Join-Path $TargetDir "CLAUDE.md"))) { return $false }
    return -not (Test-Path (Join-Path $TargetDir ".claude/project-instructions.md"))
}

# --- .gitignore merge block ---
#
# The rendered lines the merge would append to an EXISTING .gitignore. Shared by
# both modes so the dry-run list is the real run's list. The presence test is a
# WHOLE-LINE match: `/.mcp.json` is a substring of `.claude/.mcp.json`, so a
# substring test skipped the root rule on every upgrade path.
# Returns $null when there is nothing to add.
function Get-GitignoreAppendBlock {
    param([string]$SourceContent, [string]$TargetFile)
    $existingLines = @(Get-Content -Path $TargetFile -Encoding UTF8 | ForEach-Object { $_.Trim() })
    $linesToAdd = @()
    foreach ($line in ($SourceContent -split "`n")) {
        $trimmed = $line.Trim()
        if ($trimmed -and -not $trimmed.StartsWith('#') -and $existingLines -notcontains $trimmed) {
            $linesToAdd += $trimmed
        }
    }
    if ($linesToAdd.Count -eq 0) { return $null }
    $block = "`n`n# Claude Code - machine-specific files`n" + ($linesToAdd -join "`n") + "`n"
    foreach ($key in $replacements.Keys) { $block = $block.Replace($key, $replacements[$key]) }
    return $block
}

function Get-ClaudeMdSkipHint {
    param([string]$RelPath)
    if ($RelPath -ne "CLAUDE.md") { return "" }
    return " -- pass -WrapExistingClaudeMd to move its content into .claude/project-instructions.md"
}

# Exact text that would be written for a template file -- used by both modes.
function Get-RenderedContent {
    param($File)
    # An existing .gitignore is merged, not rewritten -- only the append block is written.
    if ($File.IsGitignore -and (Test-Path (Join-Path $TargetDir $File.RelPath))) {
        $block = Get-GitignoreAppendBlock -SourceContent (Get-Content -Path $File.Source -Encoding UTF8 -Raw) `
                                          -TargetFile (Join-Path $TargetDir $File.RelPath)
        if ($null -eq $block) { return "" }
        return $block
    }
    $text = Get-Content -Path $File.Source -Encoding UTF8 -Raw
    foreach ($key in $replacements.Keys) { $text = $text.Replace($key, $replacements[$key]) }
    if ($File.RelPath -eq 'PROJECT_CONTEXT.md') {
        $text = Set-ProtectedBranches -Text $text
        $text = Set-DerivedDefaults -Text $text
    }
    if (Test-ShouldMigrateClaudeMdIntoInstructions $File.RelPath) {
        $existing = Get-Content -Path (Join-Path $TargetDir "CLAUDE.md") -Encoding UTF8 -Raw
        $text = Add-ExistingClaudeMd -Rendered $text -Body $existing
    }
    return $text
}

# --- Remaining-placeholder report ---
#
# Computed over the RENDERED content in memory, so the dry run and the real run
# report the same thing. The old real-run-only version read the written files and
# therefore could not run in dry-run mode at all (that branch returns first).
$script:renderedFiles = @()

function Add-RenderedFile {
    param([string]$RelPath, [string]$Text)
    $script:renderedFiles += [PSCustomObject]@{ RelPath = $RelPath; Text = $Text }
}

function Write-RemainingPlaceholders {
    $remaining = @()
    foreach ($rendered in $script:renderedFiles) {
        $lineNum = 0
        foreach ($line in ($rendered.Text -split "`n")) {
            $lineNum++
            foreach ($m in [regex]::Matches($line, '\{\{[A-Z_]+\}\}')) {
                $remaining += [PSCustomObject]@{
                    File        = $rendered.RelPath
                    Line        = $lineNum
                    Placeholder = $m.Value
                }
            }
        }
    }

    if ($remaining.Count -gt 0) {
        Write-Host "Remaining placeholders to fill manually:" -ForegroundColor Yellow
        foreach ($group in ($remaining | Group-Object Placeholder | Sort-Object Name)) {
            Write-Host "  $($group.Name):" -ForegroundColor DarkYellow
            foreach ($item in $group.Group) {
                Write-Host "    $($item.File):$($item.Line)"
            }
        }
    }
    else {
        Write-Host "All placeholders replaced." -ForegroundColor Green
    }
}

# --- Branch protection, stated in the report ---
#
# A bootstrap that cannot protect the trunk it just configured must SAY so here.
# The hook does warn, but hook stderr never reaches the session transcript, so
# this output is the only channel that actually reaches the person running it.
function Write-BranchProtection {
    $rendered = $script:renderedFiles | Where-Object { $_.RelPath -eq 'PROJECT_CONTEXT.md' }
    if (-not $rendered) {
        Write-Host "Branch protection: PROJECT_CONTEXT.md was NOT written (kept the existing file)." -ForegroundColor Yellow
        Write-Host "  Resolved trunk is '$DefaultBranch' - check its '- **Protected branches**:' line"
        Write-Host "  yourself; a trunk that is not named there is not protected."
        return
    }
    if ($protectedBranches -eq $protectedDefault) {
        Write-Host "Branch protection: $protectedBranches (trunk '$DefaultBranch' is covered)." -ForegroundColor Green
    }
    else {
        Write-Host "Branch protection: $protectedBranches - set from the resolved trunk." -ForegroundColor Yellow
        Write-Host "  main/master are NOT protected in this project; add them to"
        Write-Host "  PROJECT_CONTEXT.md's '- **Protected branches**:' line if you want them."
    }
}

# --- autoMode.environment snippet ---
#
# autoMode is User/managed scope only: a project cannot ship one,
# which is the right polarity (a hostile repo must not widen its own trust). So
# the script cannot write this anywhere useful -- it prints a line for the user
# to paste into ~/.claude/settings.json, exactly like the legacy .mcp.json
# warning tells the user what to move by hand.
#
# ASCII dashes only: PowerShell 5.1 reads a BOM-less UTF-8 file as ANSI, so an
# em dash in a Write-Host string would reach the user as mojibake.
# v3.0.3 (item 23): this used to print a PER-REPO line naming $TargetDir as THE
# trusted repo. autoMode.environment is USER scope, so such a line makes the
# classifier read every OTHER repository as outside the trust boundary --
# measured as 58 denials across 11 sessions, 50 in one consumer. The entries are
# read from user-level-reference/settings.json at run time so this snippet cannot
# drift from the reference it points at.
#
# ReadAllLines with an explicit UTF8 encoding, never Get-Content: PowerShell 5.1
# reads a BOM-less UTF-8 file as ANSI, and a mojibaked entry pasted into
# settings.json is worse than no entry.
function Write-AutoModeSnippet {
    $ref = Join-Path (Join-Path $PSScriptRoot "user-level-reference") "settings.json"

    Write-Host "autoMode.environment (User/managed scope -- it applies to EVERY project on this" -ForegroundColor Yellow
    Write-Host "machine, so it cannot live in this project and must not name this project):" -ForegroundColor Yellow
    Write-Host ""
    if (Test-Path $ref) {
        $inArray = $false
        foreach ($line in [IO.File]::ReadAllLines($ref, [Text.Encoding]::UTF8)) {
            if (-not $inArray) {
                if ($line -match '"environment"\s*:\s*\[') { $inArray = $true }
                continue
            }
            if ($line -match '^\s*\]') { break }
            Write-Host "  $line"
        }
    }
    else {
        Write-Host "  (user-level-reference/settings.json not found next to this script --"
        Write-Host "   read the entries from the toolkit repo before editing anything.)"
    }
    Write-Host ""
    Write-Host "  Verify these entries are present in autoMode.environment in"
    Write-Host "  ~/.claude/settings.json. Do NOT append per-project variants: a line naming"
    Write-Host "  one repository as THE trusted repo makes every other repository on this"
    Write-Host "  machine read as outside the trust boundary, and the classifier will then"
    Write-Host "  ask for confirmation on ordinary commands there."
}

# --- template-sync-tools ~/.claude.json snippet -----------------------------
#
# Same reasoning as Write-AutoModeSnippet above: ~/.claude.json is user/global
# scope, this script only knows about the one project it just bootstrapped, so
# it prints the entry rather than writing it. $tsRegister/$tsExe are resolved
# once, above, before the DryRun/real-run fork, so both paths print the same
# thing -- and $tsExe is already the Win32-namespace path (this process IS the
# Win32 consumer), so ConvertTo-Json's own backslash-escaping is all that is
# needed here, unlike setup-project.sh's manual json_escape.
function Write-TemplateSyncSnippet {
    if (-not $tsRegister) { return }
    $entry = [ordered]@{
        "template-sync-tools" = [ordered]@{
            type    = "stdio"
            command = $tsExe
            args    = @()
        }
    }
    $json = ($entry | ConvertTo-Json -Depth 4)
    Write-Host "template-sync-tools (register in ~/.claude.json's mcpServers if not already" -ForegroundColor Yellow
    Write-Host "present -- this is the toolkit's OWN server, resolved from this checkout):" -ForegroundColor Yellow
    Write-Host ""
    foreach ($line in ($json -split "`r?`n")) { Write-Host "  $line" }
}

# --- DryRun output ---
if ($DryRun) {
    Write-Host ""
    Write-Host "=== DRY RUN ===" -ForegroundColor Cyan
    Write-Host "Variant:    $Variant"
    Write-Host "Project:    $ProjectName"
    Write-Host "Source:     $TemplateDir"
    Write-Host "Target:     $TargetDir"
    Write-Host ""

    Write-Host "Files to copy:" -ForegroundColor Yellow
    foreach ($f in $templateFiles) {
        $targetFile = Join-Path $TargetDir $f.RelPath
        $exists = Test-Path $targetFile
        $action = if ($f.IsGitignore -and $exists) { "APPEND" }
                  elseif (Test-ShouldMigrateClaudeMdIntoInstructions $f.RelPath) { "CREATE (existing CLAUDE.md content moved in)" }
                  elseif (Test-ShouldWrapClaudeMd $f.RelPath) { "OVERWRITE (existing content moves to .claude/project-instructions.md)" }
                  elseif ($exists -and -not $Force) { "SKIP (exists)" + (Get-ClaudeMdSkipHint $f.RelPath) }
                  elseif ($exists -and $Force) { "OVERWRITE" }
                  else { "CREATE" }
        Write-Host "  $($f.RelPath) -> $action"
        # Only files the real run would write contribute to the placeholder report.
        if (-not $action.StartsWith("SKIP")) {
            Add-RenderedFile -RelPath $f.RelPath -Text (Get-RenderedContent -File $f)
        }
    }

    Write-Host ""
    Write-Host "Replacements:" -ForegroundColor Yellow
    foreach ($key in ($replacements.Keys | Sort-Object)) {
        Write-Host "  $key -> $($replacements[$key])"
    }

    if ($warnings.Count -gt 0) {
        Write-Host ""
        Write-Host "Warnings:" -ForegroundColor Yellow
        foreach ($w in $warnings) {
            Write-Host "  [!] $w" -ForegroundColor DarkYellow
        }
    }

    Write-Host ""
    Write-Host "Manifest:" -ForegroundColor Yellow
    Write-Host "  .claude/template-manifest.json will be generated with:"
    Write-Host "    variant: $Variant"
    Write-Host "    templateRepo: $($PSScriptRoot -replace '\\', '/')"
    Write-Host "    placeholders: $($replacements.Count) values"
    Write-Host "    files: $($templateFiles.Where({ -not $_.IsGitignore }).Count) tracked"

    Write-Host ""
    $mcpPreview = Build-ProjectMcpJson
    if ($mcpPreview) {
        Write-Host "Project-level .mcp.json (would be generated at repo root):" -ForegroundColor Yellow
        foreach ($line in ($mcpPreview -split "`n")) {
            Write-Host "    $line"
        }
    }
    else {
        Write-Host "Project-level .mcp.json: (not generated - no entries for this variant/flags)" -ForegroundColor DarkGray
    }

    Write-Host ""
    Write-RemainingPlaceholders
    Write-BranchProtection

    Write-Host ""
    Write-AutoModeSnippet

    Write-Host ""
    Write-TemplateSyncSnippet

    Write-Host ""
    Write-Host "=== END DRY RUN ===" -ForegroundColor Cyan
    return
}

# --- Create target directory if needed ---
if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
    Write-Host "Created target directory: $TargetDir"
}

# --- Copy and process files ---
$copiedFiles = @()
$skippedFiles = @()

# --- Manifest tracking ---
$manifestFiles = @{}

foreach ($f in $templateFiles) {
    $targetFile = Join-Path $TargetDir $f.RelPath

    # Special handling for .gitignore (append if exists)
    if ($f.IsGitignore) {
        $sourceContent = Get-Content -Path $f.Source -Encoding UTF8 -Raw
        if (Test-Path $targetFile) {
            # Append entries not already present
            $appendBlock = Get-GitignoreAppendBlock -SourceContent $sourceContent -TargetFile $targetFile
            if ($appendBlock) {
                $existingTargetContent = [System.IO.File]::ReadAllText($targetFile, [System.Text.Encoding]::UTF8)
                # Add-Content always terminated the value with a line ending; WriteAllText does not, so append it explicitly (byte-identical to the old output, measured 2026-09-06).
                Write-Utf8NoBom -Path $targetFile -Content ($existingTargetContent + $appendBlock + "`r`n")
                $copiedFiles += "$($f.RelPath) (appended)"
                Add-RenderedFile -RelPath $f.RelPath -Text $appendBlock
            }
            else {
                $skippedFiles += "$($f.RelPath) (entries already present)"
            }
        }
        else {
            # Create new .gitignore
            $parentDir = Split-Path $targetFile -Parent
            if (-not (Test-Path $parentDir)) {
                New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
            }
            foreach ($key in $replacements.Keys) {
                $sourceContent = $sourceContent.Replace($key, $replacements[$key])
            }
            Write-Utf8NoBom -Path $targetFile -Content $sourceContent
            $copiedFiles += $f.RelPath
            Add-RenderedFile -RelPath $f.RelPath -Text $sourceContent
        }
        # gitignore is `once` ownership -- no hash regardless of branch above.
        $manifestInfo = Get-ManifestKeyAndOwnership -File $f
        if ($manifestInfo) {
            $manifestFiles[$manifestInfo.Key] = [ordered]@{ ownership = "once" }
        }
        continue
    }

    # Overwrite an existing CLAUDE.md instead of skipping it -- its content is
    # moved into the instructions seed by the branch below, not kept here.
    if (Test-ShouldWrapClaudeMd $f.RelPath) {
        $wrapped = Get-RenderedContent -File $f
        Write-Utf8NoBom -Path $targetFile -Content $wrapped
        if (Test-ShouldMigrateClaudeMdIntoInstructions ".claude/project-instructions.md") {
            $copiedFiles += "$($f.RelPath) (existing content will be moved to .claude/project-instructions.md)"
        }
        else {
            $copiedFiles += "$($f.RelPath) (overwritten; .claude/project-instructions.md is already seeded, nothing to move)"
        }
        Add-RenderedFile -RelPath $f.RelPath -Text $wrapped
        # Hash covers the content AS WRITTEN, i.e. the plain template.
        $manifestInfo = Get-ManifestKeyAndOwnership -File $f
        if ($manifestInfo) {
            if ($manifestInfo.Ownership -eq "template") {
                $manifestFiles[$manifestInfo.Key] = [ordered]@{ ownership = "template"; hash = "sha256:" + (Get-ContentHash $wrapped) }
            }
            else {
                $manifestFiles[$manifestInfo.Key] = [ordered]@{ ownership = "once" }
            }
        }
        continue
    }

    # Move a pre-existing CLAUDE.md's content into the freshly seeded
    # instructions file instead of writing it as an ordinary once-class seed --
    # see Test-ShouldMigrateClaudeMdIntoInstructions above.
    if (Test-ShouldMigrateClaudeMdIntoInstructions $f.RelPath) {
        $renderedSeed = Get-RenderedContent -File $f
        $parentDir = Split-Path $targetFile -Parent
        if (-not (Test-Path $parentDir)) {
            New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
        }
        Write-Utf8NoBom -Path $targetFile -Content $renderedSeed
        $copiedFiles += "$($f.RelPath) (existing CLAUDE.md content moved in)"
        Add-RenderedFile -RelPath $f.RelPath -Text $renderedSeed
        $manifestInfo = Get-ManifestKeyAndOwnership -File $f
        if ($manifestInfo) {
            $manifestFiles[$manifestInfo.Key] = [ordered]@{ ownership = "once" }
        }
        continue
    }

    # Skip existing files unless -Force
    if ((Test-Path $targetFile) -and -not $Force) {
        $skippedFiles += "$($f.RelPath) (exists, use -Force to overwrite)" + (Get-ClaudeMdSkipHint $f.RelPath)
        continue
    }

    # Ensure parent directory exists
    $parentDir = Split-Path $targetFile -Parent
    if (-not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }

    # Read, replace placeholders, write
    $rawContent = Get-Content -Path $f.Source -Encoding UTF8 -Raw
    $content = $rawContent
    foreach ($key in $replacements.Keys) {
        $content = $content.Replace($key, $replacements[$key])
    }
    # Same rewrite the dry run reports -- this write path does NOT go through
    # Get-RenderedContent, so the transform has to be applied here too or the two
    # modes disagree about the one line that decides whether the trunk is
    # protected. (The .sh half had exactly this bug, caught by a bootstrap test.)
    if ($f.RelPath -eq 'PROJECT_CONTEXT.md') {
        $content = Set-ProtectedBranches -Text $content
        $content = Set-DerivedDefaults -Text $content
    }
    Write-Utf8NoBom -Path $targetFile -Content $content
    $copiedFiles += $f.RelPath
    Add-RenderedFile -RelPath $f.RelPath -Text $content

    $manifestInfo = Get-ManifestKeyAndOwnership -File $f
    if ($manifestInfo) {
        if ($manifestInfo.Ownership -eq "template") {
            $manifestFiles[$manifestInfo.Key] = [ordered]@{ ownership = "template"; hash = "sha256:" + (Get-ContentHash $content) }
        }
        else {
            $manifestFiles[$manifestInfo.Key] = [ordered]@{ ownership = "once" }
        }
    }
}

# --- v4.3.2 P3: the native pre-push shim, installed through git's own shell ---
# A `!` alias runs under the sh that ships with git (Git for Windows' bash, never
# WSL's System32\bash.exe), from the top-level -- or from -C outside a
# repository, where the installer reports "not a git repository". No embedded
# quotes in the alias value: PS 5.1 mangles them in native arguments (plan R-3).
$gppNext = $null
if (Test-Path (Join-Path $TargetDir "hooks/git-pre-push.sh")) {
    $gppOk = $false
    if (Get-Command git -ErrorAction SilentlyContinue) {
        $prevEapGpp = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            & git -C $TargetDir -c "alias.cct-pre-push=!bash hooks/git-pre-push.sh --install ." cct-pre-push
            $gppOk = ($LASTEXITCODE -eq 0)
        }
        finally { $ErrorActionPreference = $prevEapGpp }
    }
    if (-not $gppOk) {
        $gppNext = "Next step: run 'bash hooks/git-pre-push.sh --install' in the project (after 'git init' if it is not a repository yet; if it printed a 'pre-push: not installed' reason above, act on that instead) -- until then git itself does not refuse pushes to the protected branches."
    }
}

# --- Summary ---
Write-Host ""
Write-Host "=== Setup Complete ===" -ForegroundColor Green
Write-Host "Variant:    $Variant"
Write-Host "Project:    $ProjectName"
Write-Host "Target:     $TargetDir"
Write-Host ""

if ($copiedFiles.Count -gt 0) {
    Write-Host "Copied/Updated:" -ForegroundColor Green
    foreach ($f in $copiedFiles) {
        Write-Host "  [+] $f"
    }
}

if ($skippedFiles.Count -gt 0) {
    Write-Host ""
    Write-Host "Skipped:" -ForegroundColor Yellow
    foreach ($f in $skippedFiles) {
        Write-Host "  [-] $f"
    }
}

if ($warnings.Count -gt 0) {
    Write-Host ""
    Write-Host "Warnings:" -ForegroundColor Yellow
    foreach ($w in $warnings) {
        Write-Host "  [!] $w" -ForegroundColor DarkYellow
    }
}

# --- Generate template manifest ---
# Same $ErrorActionPreference = 'Stop' trap as the default-branch detection above
# (:153-175): a toolkit extracted without .git (e.g. a ZIP download) makes git
# write "not a git repository" to stderr, which under 'Stop' is a terminating
# error -- aborting the script here, after most files are already written but
# before the manifest and the auto-mode snippet, leaves a bootstrap that LOOKS
# complete and can never sync. Guard it the same way: fall back to "unknown".
$templateCommit = "unknown"
$prevEapHead = $ErrorActionPreference
$ErrorActionPreference = "Continue"
try {
    $headOut = (& git -C $PSScriptRoot rev-parse HEAD 2>$null)
    if ($LASTEXITCODE -eq 0 -and $headOut) { $templateCommit = $headOut }
}
finally { $ErrorActionPreference = $prevEapHead }

# DERIVED, never a literal -- see the matching comment in setup-project.sh. A
# hardcoded "v3.1.0" survived the v3.1.1 bump and stamped projects with a tag
# that did not match template_commit. VERSION line 1 is the single source, read
# from the file rather than `git describe` so an export with no tags still
# stamps the truth.
$templateVersion = $null
$versionPath = Join-Path $PSScriptRoot "VERSION"
if (Test-Path $versionPath) {
    $versionLine = (Get-Content $versionPath -TotalCount 1)
    if ($versionLine -and $versionLine.Trim()) { $templateVersion = "v" + $versionLine.Trim() }
}
# $null, not "unknown": ConvertTo-Json writes it as JSON null, which is the
# value the v3 contract names and what the sync server emits from the same
# condition. A sentinel string is truthy and passes a consumer's `is None`
# check before failing as a ref. $templateCommit keeps "unknown" -- that IS its
# contract.

# Build placeholders map (only actually-provided values)
$placeholderMap = [ordered]@{}
$placeholderMap['PROJECT_NAME'] = $ProjectName
$placeholderMap['PROJECT_NAME_LOWER'] = $ProjectName.ToLower()
if ($RepoUrl)      { $placeholderMap['REPO_URL']      = $RepoUrl }
if ($SolutionFile) { $placeholderMap['SOLUTION_FILE']  = $SolutionFile }
if ($TechStack)    { $placeholderMap['TECH_STACK']     = $TechStack }
if ($WorktreeBase) { $placeholderMap['WORKTREE_BASE']  = $WorktreeBase }
# v4.0.2 item 4: defaults to `none`, matching the $replacements site above.
if ($LogPath) { $placeholderMap['LOG_PATH'] = $LogPath } else { $placeholderMap['LOG_PATH'] = 'none' }
if ($MauiProject)  { $placeholderMap['MAUI_PROJECT']   = $MauiProject }
if ($TestProject)  { $placeholderMap['TEST_PROJECT']   = $TestProject }
if ($DbPath)       { $placeholderMap['DB_DIRECTORY']   = $DbPath }
if ($DbFilename)   { $placeholderMap['DB_FILENAME']    = $DbFilename }
if ($DbPath -and $DbFilename) { $placeholderMap['DB_PATH'] = Join-Path $DbPath $DbFilename }
if ($Variant -eq "java") {
    $placeholderMap['JAVA_VERSION'] = $replacements['{{JAVA_VERSION}}']
    $placeholderMap['BUILD_COMMAND'] = $replacements['{{BUILD_COMMAND}}']
    $placeholderMap['TEST_COMMAND']  = $replacements['{{TEST_COMMAND}}']
    $placeholderMap['FORMAT_COMMAND'] = $replacements['{{FORMAT_COMMAND}}']
    $placeholderMap['LINT_COMMAND']  = $replacements['{{LINT_COMMAND}}']
}
if ($Variant -eq "python") {
    $placeholderMap['PYTHON_VERSION'] = $replacements['{{PYTHON_VERSION}}']
    $placeholderMap['BUILD_COMMAND'] = $replacements['{{BUILD_COMMAND}}']
    $placeholderMap['TEST_COMMAND']  = $replacements['{{TEST_COMMAND}}']
    $placeholderMap['FORMAT_COMMAND'] = $replacements['{{FORMAT_COMMAND}}']
    $placeholderMap['LINT_COMMAND']  = $replacements['{{LINT_COMMAND}}']
}

# Command values and the default branch, whichever way they were set (explicit flag
# or variant default) -- the manifest must record what was actually substituted.
foreach ($name in @('DEFAULT_BRANCH', 'BUILD_COMMAND', 'TEST_COMMAND', 'FORMAT_COMMAND', 'LINT_COMMAND', 'GATE_COMMAND', 'POST_EDIT_BUILD', 'GATE_CHECKED_BRANCHES')) {
    if ($replacements.ContainsKey("{{$name}}")) { $placeholderMap[$name] = $replacements["{{$name}}"] }
}

# Rerun preservation: under manifest v3 a file absent from `files` is
# project-owned BY DEFINITION, so rebuilding the manifest from only this
# run's writes would silently unshare every template file the run did not
# touch. Merge instead -- entries this run wrote (already in $manifestFiles)
# win; every other old entry (even one whose file has since vanished from
# the target; the sync server is the right place to report that) is carried
# forward verbatim.
$existingManifestPath = Join-Path (Join-Path $TargetDir ".claude") "template-manifest.json"
if (Test-Path $existingManifestPath) {
    try {
        $oldManifest = Get-Content -Path $existingManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($oldManifest.files) {
            foreach ($prop in $oldManifest.files.PSObject.Properties) {
                if (-not $manifestFiles.ContainsKey($prop.Name)) {
                    # [ordered], like every other manifest entry: a plain @{} serialises its
                    # keys in a per-process order under PowerShell 7's randomized string
                    # hashing, so a plain re-run could rewrite identical entries with
                    # `hash` and `ownership` swapped (measured 1 in 8 processes, 2026-09-28).
                    $oldEntry = [ordered]@{ ownership = $prop.Value.ownership }
                    if ($prop.Value.PSObject.Properties.Name -contains 'hash') {
                        $oldEntry['hash'] = $prop.Value.hash
                    }
                    $manifestFiles[$prop.Name] = $oldEntry
                }
            }
        }
    }
    catch {
        # Unreadable/corrupt old manifest -- proceed with this run's entries only.
    }
}

# Build ordered files map
$orderedFiles = [ordered]@{}
foreach ($key in ($manifestFiles.Keys | Sort-Object)) {
    $orderedFiles[$key] = $manifestFiles[$key]
}

$manifest = [ordered]@{
    manifest_version   = 4
    variant            = $Variant
    templateRepo       = ($PSScriptRoot -replace '\\', '/')
    template_version   = $templateVersion
    template_commit    = $templateCommit
    # >=4.1.0 (MIN_SERVER_FOR_V4, server/src/template_sync/v3.py): a v3-era
    # server has no region-less CLAUDE.md handling and no instructions_file
    # declaration -- refusing it
    # loudly on a v4 manifest is the documented v4.1 decision (spec sect 8,
    # "Decisions taken" item 2). See setup-project.sh for the full note; this
    # replaces the old >=0.3.2 floor, which guarded the v3 region splice, now
    # retired for CLAUDE.md.
    requires_server    = ">=4.1.0"
    placeholders       = $placeholderMap
    files              = $orderedFiles
    # v4 declaration key (spec sect 5 header; server/src/template_sync/mcp.py
    # _load_manifest requires it when manifest_version == 4). A literal
    # constant, the same path as INSTRUCTIONS_FILE_DEFAULT in
    # server/src/template_sync/v3.py. `agent_grants` is still written although
    # v5.0 removed the mechanism: 4.1-4.6 servers require it when they load a
    # v4 manifest, and a v5.0 server accepts it and ignores it.
    instructions_file  = ".claude/project-instructions.md"
    agent_grants       = ".claude/agent-grants.json"
}
if ($script:classifierFallback) { $manifest.classifier = "powershell-fallback" }

# ConvertTo-Json (PS 5.1) writes `r`n between lines and no trailing newline at
# all -- a prettier-checked consumer (or template_verify's manifest_bytes
# line, v4.0.1 item 22) goes red on a ps1-bootstrapped manifest even though
# the JSON content itself is correct. Normalize to LF-only, one trailing LF,
# matching what the server's own finalize/migrate writers produce (v4.0.1
# item 12) and what setup-project.sh's manifest writer already produces.
$manifestJson = (($manifest | ConvertTo-Json -Depth 4) -replace "`r`n", "`n") + "`n"
$manifestPath = Join-Path (Join-Path $TargetDir ".claude") "template-manifest.json"
$manifestDir  = Split-Path $manifestPath -Parent
if (-not (Test-Path $manifestDir)) {
    New-Item -ItemType Directory -Path $manifestDir -Force | Out-Null
}
Write-Utf8NoBom -Path $manifestPath -Content $manifestJson
$copiedFiles += ".claude/template-manifest.json"
Write-Host "  [+] .claude/template-manifest.json (generated)" -ForegroundColor Green

# --- Generate project-level .mcp.json if any entries apply ---
#
# MUST be the REPO ROOT. Claude Code reads project-scope MCP servers only from
# <project-root>/.mcp.json; <project>/.claude/.mcp.json is an open upstream
# feature request, not current behaviour. Earlier versions of this script wrote
# the .claude/ path, so those servers never loaded.
$mcpJsonContent = Build-ProjectMcpJson
if ($mcpJsonContent) {
    $mcpJsonPath = Join-Path $TargetDir ".mcp.json"
    $legacyMcpPath = Join-Path (Join-Path $TargetDir ".claude") ".mcp.json"

    if (Test-Path $legacyMcpPath) {
        Write-Host "  [!] .claude/.mcp.json found -- that path is NOT read by Claude Code." -ForegroundColor Yellow
        Write-Host "      Its servers have never loaded. Merge anything you need into .mcp.json, then delete it." -ForegroundColor Yellow
    }

    if ((Test-Path $mcpJsonPath) -and -not $Force) {
        # Never clobber a hand-maintained root file -- several repos already have one.
        Write-Host "  [-] .mcp.json (exists -- left untouched; use -Force to overwrite)" -ForegroundColor Yellow
        $names = ([regex]::Matches($mcpJsonContent, '"([a-zA-Z_-]+)"\s*:\s*\{') | ForEach-Object { $_.Groups[1].Value }) -join ' '
        Write-Host "      Servers this variant would add: $names" -ForegroundColor DarkGray
    }
    else {
        Write-Utf8NoBom -Path $mcpJsonPath -Content $mcpJsonContent
        Write-Host "  [+] .mcp.json (generated at repo root)" -ForegroundColor Green
    }
}

# --- v6.1: enable the .NET / Rust server plugin for THIS clone, only when installed ---
# Detection fails toward the tip, never toward enabling. Local scope writes the
# gitignored .claude/settings.local.json.
$srvPlugin = $null; $srvWhat = $null
if ($Variant -in @("dotnet", "dotnet-maui")) { $srvPlugin = "dotnet-tools"; $srvWhat = ".NET build/test tools" }
elseif ($Variant -eq "rust-tauri")           { $srvPlugin = "rust-tools";   $srvWhat = "Rust build/test tools" }
if ($srvPlugin) {
    $srvEnabled = $false
    if (Get-Command claude -ErrorAction SilentlyContinue) {
        try {
            $srvList = (& claude plugin list 2>$null) -join "`n"
            if ($srvList -like "*$srvPlugin@dagonet*") {
                Push-Location $TargetDir
                try { & claude plugin enable "$srvPlugin@dagonet" --scope local *> $null; $srvEnabled = ($LASTEXITCODE -eq 0) }
                finally { Pop-Location }
            }
        } catch { $srvEnabled = $false }
    }
    if ($srvEnabled) {
        Write-Host "  [+] $srvPlugin@dagonet enabled for this clone (local scope)" -ForegroundColor Green
    }
    else {
        Write-Host "Tip: claude plugin install $srvPlugin@dagonet adds $srvWhat (needs uv)."
    }
}

# --- Check for remaining placeholders ---
Write-Host ""
Write-RemainingPlaceholders
Write-BranchProtection

Write-Host ""
Write-AutoModeSnippet

Write-Host ""
Write-TemplateSyncSnippet

Write-Host ""
Write-Host "Next step (the cct plugin, once per machine): in Claude Code run"
Write-Host "  /plugin marketplace add dagonet/claude-code-toolkit"
Write-Host "  /plugin install cct@dagonet"
Write-Host "then restart the session. Without it, this project's guard refuses every tool."

# --- v4.0.1 item 22: verify the freshly-bootstrapped project (last step) ---
# $tsExe/$tsRegister are resolved above, once, before the DryRun/real-run
# fork. A FAIL line is reported, not fatal -- setup's job is done by this
# point; the user reads the lines and the remedy text names the fix.
if ($tsRegister -and $tsExe) {
    Write-Host ""
    Write-Host "Verifying the bootstrap:"
    & $tsExe --verify $TargetDir --template-repo $PSScriptRoot
    $verifyRc = $LASTEXITCODE
    if ($verifyRc -ne 0) {
        Write-Host "  (verify reported FAIL line(s) above -- not fatal to setup; each remedy names the fix)"
    }
}

Write-Host ""
if ($gppNext) { Write-Host $gppNext }
