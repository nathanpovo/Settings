Set-PSReadLineOption -PredictionViewStyle ListView

# https://stackoverflow.com/questions/8264655/how-to-make-powershell-tab-completion-work-like-bash/37715242#37715242
Set-PSReadlineKeyHandler -Key Tab -Function MenuComplete

# initialize oh-my-posh
oh-my-posh init pwsh --config "$HOME\Documents\PowerShell\theme.omp.json" | Invoke-Expression
# then stash away the prompt() that oh-my-posh sets
$Global:__OriginalPrompt = $function:Prompt

fnm env --use-on-cd --version-file-strategy recursive --shell powershell | Out-String | Invoke-Expression

# https://stackoverflow.com/questions/17794507/reload-the-path-in-powershell
function ReloadPathEnvironmentVariables {
    Write-Output "Refreshing the path environment variable...";
    $env:PATH = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User");
}
New-Alias -Name reload -Value ReloadPathEnvironmentVariables

# https://superuser.com/questions/675837/equivalent-of-cmds-where-in-powershell
function WhereAll {
    Get-Command -All $args
}

Remove-Item alias:\where -Force
Set-Alias where WhereAll

. "$HOME\Documents\PowerShell\Completions\fnm.ps1"

# PowerShell parameter completion shim for the dotnet CLI
# https://learn.microsoft.com/en-us/dotnet/core/tools/enable-tab-autocomplete#powershell
Register-ArgumentCompleter -Native -CommandName dotnet -ScriptBlock {
    param($wordToComplete, $commandAst, $cursorPosition)
        dotnet complete --position $cursorPosition "$commandAst" | ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
}

# https://learn.microsoft.com/en-us/powershell/scripting/learn/shell/using-keyhandlers?view=powershell-7.5
# https://www.hanselman.com/blog/you-should-be-customizing-your-powershell-prompt-with-psreadline
# https://learn.microsoft.com/en-us/powershell/module/psreadline/set-psreadlinekeyhandler?view=powershell-7.5&viewFallbackFrom=powershell-7.2#example-2-bind-a-key-to-a-script-block

# This is an example of a macro that you might use to execute a command.
# This will add the command to history.
Set-PSReadLineKeyHandler -Key Ctrl+Shift+b `
                         -BriefDescription BuildCurrentDirectory `
                         -LongDescription "Build the current directory" `
                         -ScriptBlock {
    [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
    [Microsoft.PowerShell.PSConsoleReadLine]::Insert("dotnet build")
    [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
}

# This will add the command to history.
Set-PSReadLineKeyHandler -Key Ctrl+e `
                         -BriefDescription OpenCurrentDirectory `
                         -LongDescription "Open current directory in file explorer" `
                         -ScriptBlock {
    [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
    [Microsoft.PowerShell.PSConsoleReadLine]::Insert("explorer .")
    [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
}

#region Shell Integration

# Based on the documentation for windows terminal
# https://learn.microsoft.com/en-gb/windows/terminal/tutorials/shell-integration#oh-my-posh-setup

function Global:__Terminal-Get-LastExitCode {
  if ($? -eq $True) { return 0 }
  $LastHistoryEntry = $(Get-History -Count 1)
  $IsPowerShellError = $Error[0].InvocationInfo.HistoryId -eq $LastHistoryEntry.Id
  if ($IsPowerShellError) { return -1 }
  return $LastExitCode
}

function prompt {
  $gle = $(__Terminal-Get-LastExitCode);
  $LastHistoryEntry = $(Get-History -Count 1)
  if ($Global:__LastHistoryId -ne -1) {
    if ($LastHistoryEntry.Id -eq $Global:__LastHistoryId) {
      $out += "`e]133;D`a"
    } else {
      $out += "`e]133;D;$gle`a"
    }
  }
  $loc = $($executionContext.SessionState.Path.CurrentLocation);
  $out += "`e]133;A$([char]07)";
  $out += "`e]9;9;`"$loc`"$([char]07)";
  
  $out += $Global:__OriginalPrompt.Invoke(); # <-- This line adds the original prompt back

  $out += "`e]133;B$([char]07)";
  $Global:__LastHistoryId = $LastHistoryEntry.Id
  return $out
}

#endregion

# https://github.com/fork-dev/TrackerWin/issues/416
function Invoke-Fork {
    param([string]$Path = '.')

    # -LiteralPath so [ ] * ? in folder names aren't treated as wildcards
    $resolved = Resolve-Path -LiteralPath $Path -ErrorAction Stop
    if ($resolved.Provider.Name -ne 'FileSystem') {
        throw "Not a file system path: $Path"
    }
    $resolvedPath = $resolved.ProviderPath

    # Fork's window, if it's already running
    $forkWindow = Get-Process -Name Fork -ErrorAction SilentlyContinue |
        Where-Object MainWindowHandle -ne 0 |
        Select-Object -First 1 -ExpandProperty MainWindowHandle

    # Call the real executable, not the Velopack stub one folder up,
    # which loses the path and starts a new window. Started this way
    # (rather than with &) so we get a process object to wait on.
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new("$env:LOCALAPPDATA\Fork\current\Fork.exe")
    $startInfo.ArgumentList.Add($resolvedPath)
    $startInfo.WorkingDirectory = (Get-Location -PSProvider FileSystem).ProviderPath
    $forkProcess = [System.Diagnostics.Process]::Start($startInfo)

    # Fork takes the repo but doesn't restore a minimized window
    if ($forkWindow) {
        # The new process hands the repo to the running Fork and exits.
        # Wait for that, so the restore happens after the handoff.
        [void]$forkProcess.WaitForExit(5000)

        # IsIconic (is the window minimized?) and ShowWindowAsync (restore it)
        # are Windows API functions with no PowerShell equivalent, so Add-Type
        # compiles a C# wrapper for them. Compiling takes a moment, so it is
        # done here rather than when the profile loads.
        # https://stackoverflow.com/questions/42566799/how-to-bring-focus-to-window-by-process-name/58548853#58548853
        if (-not ('Win32.ForkWindow' -as [type])) {
            Add-Type -Namespace Win32 -Name ForkWindow -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr hWnd, int nCmdShow);
'@
        }
        # SW_RESTORE returns the window to how it was before it was minimized,
        # so a maximized Fork comes back maximized.
        if ([Win32.ForkWindow]::IsIconic($forkWindow)) {
            [void][Win32.ForkWindow]::ShowWindowAsync($forkWindow, 9)  # SW_RESTORE
        }
    }
    $forkProcess.Dispose()
}
Set-Alias fork Invoke-Fork
