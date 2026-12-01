Option Explicit
Dim shell, fso, script, launcher
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
launcher = fso.BuildPath(fso.GetParentFolderName(WScript.ScriptFullName), "CodexStatus.exe")
If fso.FileExists(launcher) Then
    shell.Run """" & launcher & """", 1, False
Else
    script = fso.BuildPath(fso.GetParentFolderName(WScript.ScriptFullName), "Codex-Status.ps1")
    shell.Run "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & script & """", 0, False
End If
