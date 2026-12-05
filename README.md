# PowerShell

### Installation

Installing using Winget

```
winget install -i --exact --source winget --id Microsoft.PowerShell
```

### Set up synchronized settings

According to the [documentation](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_profiles?view=powershell-7.4), the profile settings for the current user can be found at `$HOME\Documents\PowerShell`

- Open PowerShell as Administrator.
- Delete existing profile file (skip this step if there is no existing profile file):

``` powershell
Remove-Item -Path $HOME\Documents\PowerShell -Force -Recurse
```

- Create symlink to synchronized directory:

``` powershell
New-Item -ItemType SymbolicLink -Path "$HOME\Documents\PowerShell" -Target "C:\Projects\Settings\PowerShell"
```

# Windows-Terminal-Settings

### Set up synchronized settings

- Open PowerShell as Administrator.
- Delete existing settings directory:

``` powershell
Remove-Item -Path $Env:LocalAppData\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json -Force –Recurse
```

- Create symlink to synchronized directory:

``` powershell
New-Item -ItemType SymbolicLink -Path "$Env:LocalAppData\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json" -Target "C:\Projects\Settings\Windows-Terminal-Settings\settings.json"
```

Guide taken from [here](https://blog.novacare.no/advanced-setup-for-windows-terminal/).

## Icons

See the following links about icons

https://github.com/microsoft/terminal/issues/1918
https://github.com/TheFern2/windows-terminal-icons
https://github.com/microsoft/terminal/tree/main/src/cascadia/CascadiaPackage/ProfileIcons

# Git

### Set VS Code as the editor

Set the global default editor using:

```bash
git config --global core.editor "code --wait"
```

verify with:

```bash
git config --global -e
```

Reference https://stackoverflow.com/questions/30024353/how-can-i-use-visual-studio-code-as-the-default-editor-for-git

### `.git-blame-ignore-revs`

The `.git-blame-ignore-revs` file at the root directory of a repository can be used to easily exclude commits that are not helpful in git blame (such as running `prettier` or `CSharpier` in the repo).

If using a **`git` version equal to or greater than `2.53.0`**, run the command:

```powershell
git config --global blame.ignoreRevsFile ':(optional).git-blame-ignore-revs'
```

This will set the `blame.ignoreRevsFile` git option to use `.git-blame-ignore-revs` if it is found in the repository. If the file is not found, git blame will continue working as usual.

If using a **`git` version lower than `2.53.0`**, run the command inside the repository:

```powershell
git config blame.ignoreRevsFile .git-blame-ignore-revs
```

This will work if you are on a branch that has the file `.git-blame-ignore-revs`. For that reason, **it is better to set the optional global config** specified above.

#### References

https://docs.github.com/en/repositories/working-with-files/using-files/viewing-and-understanding-files#ignore-commits-in-the-blame-view

https://paul.af/git-blame-ignore-revs

https://stackoverflow.com/questions/70435937/git-blame-with-optional-ignorerevsfile

### Long Path support in Windows

[Enabling long path support in Windows](https://superuser.com/questions/1807770/how-to-enable-long-paths-on-windows-11-home) is not enough for `git` to pick up on the change. The following config change is required to turn on long path support in `git`:

```powershell
git config --global core.longpaths true
```

Without this config change, `git` will error out on cloning repos with long paths.

# Fork

### Set up synchronized settings

On Windows, the path to where Fork stores the custom commands is `%localappdata%\Fork\custom-commands.json`.

Note that Fork deletes and re-creates the `custom-commands.json` file whenever a change is done to a a custom command in Fork so a symlink directly to the file will not work for long as it will eventually be deleted. Instead, the entire directory can be symlinked. The `.gitignore` file in this repository will ignore all files other than `custom-commands.json` to prevent any unnecessary files from being committed to the repository.

- Open PowerShell as Administrator.
- Move the existing Fork localappdata directory:

``` powershell
Move-Item $env:LOCALAPPDATA\Fork "C:\Projects\Settings\Fork"
```

- Create symlink to synchronized directory:

``` powershell
New-Item -ItemType SymbolicLink -Path $env:LOCALAPPDATA\Fork -Target "C:\Projects\Settings\Fork"
```

# fnm

Source - https://github.com/Schniz/fnm

### Installation

```powershell
winget install -i --exact --source winget --id Schniz.fnm
```

### Interactions

Using `fnm` for `node` and `npm` can cause some issues when the application trying to use `node` or `npm` does not find it in the usual place. The following sections describe workarounds for using various with `fnm`.

#### `husky`

Create a `.huskyrc` file:

- Using `bash`: `touch ~/.huskyrc`
- Using `PowerShell`: `New-Item -ItemType file ~/.huskyrc`

Add the command `eval "$(fnm env --use-on-cd)"` to the file.

Alternatively, create a sumbolic link to the `.husky` file in this repo using:

```powershell
New-Item -ItemType SymbolicLink -Path "~/.huskyrc" -Target "C:\Projects\Settings\fnm\.husky"
```

##### Additional info

https://github.com/Schniz/fnm/issues/668#issuecomment-1483917214

https://github.com/microsoft/vscode/issues/130100#issuecomment-1046181065

https://typicode.github.io/husky/troubleshooting.html#command-not-found

https://github.com/Schniz/fnm/tree/5e075f05d4920b4afe35edec448765d1fa02dc32#bash
