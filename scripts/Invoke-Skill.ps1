<#
.SYNOPSIS
PowerShell runner for standalone skill repository web-realtime-websocket-sse-ui.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/web-realtime-websocket-sse-ui'
)

$ErrorActionPreference = 'Stop'
$SkillId = '024'
$SkillSlug = 'web-realtime-websocket-sse-ui'
$RepoUrl = 'https://github.com/vbc-official/web-realtime-websocket-sse-ui.git'

$RequiredInputs = @(
    @{ Field = 'Transport & Protocol'; Detail = 'SSE (`EventSource` / `fetch` streaming) or WebSocket (`wss://`), plus auth mechanism (cookies vs. short-lived ticket).' },
    @{ Field = 'Event Schema & Rate'; Detail = 'Message types, sequence/version fields, and expected peak messages per second.' },
    @{ Field = 'UI State Integration'; Detail = 'Whether events patch TanStack Query cache, append to a virtualized log, or update Zustand state.' },
    @{ Field = 'Connection Lifecycle Rules'; Detail = 'Behavior on tab backgrounding, network offline/online events, and logout.' }
)
$Checklist = @(
    'Resilient SSE or WebSocket client manager with connection state machine.',
    'Exponential backoff + jitter reconnect and `online`/`offline` listeners.',
    'Idempotent message handler with sequence-gap resync and rAF/interval batching.',
    'Verified clean teardown on unmount/logout and burst-load stability.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Resilient Real-Time UI Updates via WebSockets and SSE'
            Category = 'Frontend & Web Engineering'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
