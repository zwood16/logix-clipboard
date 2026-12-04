# Logix Clipboard

Logix Clipboard is a Windows background listener that lets you paste rung text into Studio 5000 Logix Designer. The text can come from an L5X file, a chat window, the [l5x-tools](https://github.com/zwood16/l5x-tools-plugin) ladder viewer, or another computer over RDP.

Studio 5000 ignores plain text when you paste rungs. It only pastes from its own clipboard formats, `Neutral Text Rung` and `Neutral Text Multiple Rungs`. Logix Clipboard watches the clipboard. When the plain text on it is valid L5X rung text, the listener adds Studio's format next to the text. The plain text stays on the clipboard, so pasting into other apps works as before.

Run it on the Windows machine where Studio 5000 runs, in your logged-in desktop session. If Studio runs in a VM that you reach over RDP, install it in the VM. Linux RDP clients such as Remmina and FreeRDP only carry plain text, and the listener converts the text when it arrives.

> [!NOTE]
> This project is not affiliated with Rockwell Automation.

## Install

Logix Clipboard needs Windows PowerShell 5.1, which is built into Windows. There is no build step. The C# code is compiled when the listener starts.

Run this in PowerShell or a command prompt:

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://raw.githubusercontent.com/zwood16/logix-clipboard/main/install.ps1 | iex"
```

The installer downloads `LogixClipboard.ps1` and `LogixClipboard.cs` from the `main` branch and runs `LogixClipboard.ps1 -Install`. That copies both files to `%LOCALAPPDATA%\LogixClipboard`, adds a `Logix Clipboard` shortcut to your Startup folder so the listener starts at logon, and starts the listener now.

To update, run the same command again. The installer stops the running listener, replaces the files and starts the listener again. It prints `Installed`, `Updated from version X to Y` or `Reinstalled`.

If you installed the older Studio Clipboard Converter from the l5x-tools repository, the installer removes it: the Startup shortcut, the running listener and `%LOCALAPPDATA%\StudioClipboard`.

To install from another branch or tag, set `LOGIX_CLIPBOARD_REF` first:

```powershell
$env:LOGIX_CLIPBOARD_REF = 'dev'; irm https://raw.githubusercontent.com/zwood16/logix-clipboard/main/install.ps1 | iex
```

### Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\LogixClipboard\LogixClipboard.ps1" -Uninstall
```

This removes the Startup shortcut, stops the listener and deletes the installed files.

## Usage

Once installed, copy rung text anywhere and press Ctrl+V in a Studio 5000 ladder routine.

Only one listener runs at a time. A second start exits with `Already running`.

The log is at `%LOCALAPPDATA%\LogixClipboard\log.txt`. It records start-up, conversions and errors, and is cleared when it passes 1 MB.

`LogixClipboard.ps1` has these modes. Run them from the install folder or from a clone of this repository.

| Command | What it does |
| ------- | ------------ |
| `LogixClipboard.ps1` | Runs the listener in the foreground. Press Ctrl+C to stop it. |
| `LogixClipboard.ps1 -Install` | Installs or updates from this copy of the script. |
| `LogixClipboard.ps1 -Uninstall` | Removes the shortcut, stops the listener and deletes the installed copy. |
| `LogixClipboard.ps1 -Version` | Prints the script version, the installed version and whether a listener is running. |
| `LogixClipboard.ps1 -Once` | Converts what is on the clipboard now, once. |
| `LogixClipboard.ps1 -Test -InputText 'XIC(a)OTE(b);'` | Prints the conversion of some text without touching the clipboard. |

Run each one as `powershell -ExecutionPolicy Bypass -File LogixClipboard.ps1 <switch>`.

## What it converts

The input is L5X neutral rung text: one or more rungs, separated by `;`, newlines or both.

```
XIC(a_bool)[OTE(a_value),CPT(a_dint,(a_timer.ACC + 5) * 2.0)];
MOVE('Text (x)',a_string);
```

The listener adds this as `Neutral Text Multiple Rungs`, ANSI encoded and NUL terminated:

```
XIC{a_bool}[OTE{a_value},CPT{a_dint,(a_timer.ACC + 5) * 2.0}];   MOVE{'Text (x)',a_string};   
```

- Only the parentheses around an instruction's operand list become braces. Parentheses in expressions and string literals stay. So do the square brackets for branches and array subscripts.
- Spaces between instructions are dropped. Spaces inside operands stay.
- One rung uses `Neutral Text Rung`. Several rungs use `Neutral Text Multiple Rungs`.

The listener leaves these alone:

- Text that isn't valid rung text, such as prose, code, unbalanced brackets or a newline inside an operand list.
- Studio's own copies, which already carry its formats.

Limitations:

- Rung comments are not carried. Studio's text formats have no place for them.
- Studio's format is ANSI (Windows-1252). Characters outside it in string literals become `?`.
- When the listener converts text, it rewrites the clipboard with only the plain text and Studio's format. Other formats from the source app, such as HTML, are dropped. This only happens for valid rung text.

Tested with Logix Designer v37.11 on Windows 11, pasting locally and from Linux over RDP.

## Development

| File | Contents |
| ---- | -------- |
| `LogixClipboard.cs` | `RungConverter` converts the text. `ClipboardIO` reads and writes the clipboard through Win32. `ClipboardListener` is a message-only window registered with `AddClipboardFormatListener`. |
| `LogixClipboard.ps1` | The entry point and its modes. |
| `install.ps1` | The one-line installer. It downloads the two files above and runs `-Install`. |
| `test.ps1` | Converter tests. They don't touch the clipboard. |
| `test-clipboard.ps1` | Integration tests. They overwrite the clipboard and start and stop a listener. |
| `test-install.ps1` | Tests `-Install`, `-Uninstall` and `-Version` in temp directories. It stops any running listener. |
| `debug/dump_clip.ps1` | Lists every clipboard format and writes each one to `<id>_<name>.bin`. Use it to see what an app such as Studio puts on the clipboard. Takes `-OutDir`. |
| `debug/set_clip.ps1` | Empties the clipboard and writes the formats you give it, without the converter. Takes `-Neutral`, `-Format` and `-Plain`. |

Run the tests from the repository folder:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File test.ps1
powershell -NoProfile -STA -ExecutionPolicy Bypass -File test-clipboard.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File test-install.ps1
```

The debug scripts and `test-clipboard.ps1` must run in an STA PowerShell in the interactive desktop session. For example:

```powershell
powershell -NoProfile -STA -ExecutionPolicy Bypass -File debug\set_clip.ps1 -Neutral 'XIC{a_bool}OTE{a_value};   '
```

To test `install.ps1` before pushing, point `LOGIX_CLIPBOARD_SOURCE` at a local folder. The installer copies the files from there instead of downloading them:

```powershell
$env:LOGIX_CLIPBOARD_SOURCE = (Get-Location).Path; Get-Content install.ps1 -Raw | iex
```
