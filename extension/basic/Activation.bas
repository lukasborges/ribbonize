' Turns on the Ribbon look for the current user, without sudo:
'  - copies the Ribbonize GTK theme and the open-libreoffice.sh script from the extension
'    into ~/.local/share (themes/Ribbonize and ribbonize/);
'  - writes launchers in ~/.local/share/applications that open LibreOffice through
'    that script, which picks the light or dark theme from the system (the menu and
'    double-clicking files then use them);
'  - writes libreoffice, soffice, lowriter... commands in ~/.local/bin, which comes
'    before /usr/bin in the usual PATH, for LibreOffice started from a terminal.
' LibreOffice picks its VCL plugin and theme before loading extensions, so it restarts
' after enabling. On the first start after installing, it asks once whether to enable.
Option Explicit

Const EXTENSION_ID = "org.ribbonize.extension"
Const THEME_NAME = "Ribbonize"
Const LAUNCHER_SCRIPT = "open-libreoffice.sh"
Const LAUNCHER_MARK = "X-Ribbonize=true"
Const COMMAND_MARK = "# X-Ribbonize=true"
Const ASKED_FILE = "ribbonize-asked"

Const LIGHT_START_CENTER_BACKGROUND = &HE6E6E6
Const LIGHT_START_CENTER_TEXT = &H444444
Const DARK_START_CENTER_BACKGROUND = &H1F1F1F
Const DARK_START_CENTER_TEXT = &HD6D6D6
Const LIBREOFFICE_START_CENTER_BACKGROUND = &H666666
Const LIGHT_CANVAS = &HE6E6E6
Const DARK_CANVAS = &H1F1F1F
Const LIBREOFFICE_START_CENTER_TEXT = &HEEEEEE

Const MSG_YES_NO_QUESTION = 36
Const ANSWER_YES = 6

' The single on/off button: enables when the launcher script is missing, disables otherwise.
Sub Toggle
	If FileExists(UserDataUrl("ribbonize/" & LAUNCHER_SCRIPT)) Then Disable Else Enable
End Sub

' The label next to the button's icon on the Extension tab.
Sub ToggleLabel
	Toggle
End Sub

Sub Enable
	Dim skipped As String, message As String
	skipped = EnableForCurrentUser()
	MarkAsked()
	message = Localized("enabled")
	If skipped <> "" Then message = Localized("enabled_except") & Chr(10) & skipped
	OfferRestart(message)
End Sub

Sub Disable
	DisableForCurrentUser()
	MarkAsked()
	OfferRestart(Localized("disabled"))
End Sub

Sub OfferRestart(message As String)
	If MsgBox(message & Chr(10) & Chr(10) & Localized("restart_now"), MSG_YES_NO_QUESTION, "Ribbonize") = ANSWER_YES Then Restart
End Sub

' Variants without a message box, for running from the command line.
Sub EnableQuietly
	EnableForCurrentUser()
End Sub

Sub DisableQuietly
	DisableForCurrentUser()
End Sub

' Bound to the "Start Application" event.
Sub AtStartup
	AdjustColors()
	If ShouldAskToEnable() Then AskToEnable()
End Sub

' The Start Center colors and the canvas around the page do not come from the GTK
' theme, so they follow here the mode that the launcher script picked.
Sub AdjustColors
	Dim gtkTheme As String
	gtkTheme = Environ("GTK_THEME")
	If gtkTheme = THEME_NAME & ":dark" Then
		SetStartCenterColors(DARK_START_CENTER_BACKGROUND, DARK_START_CENTER_TEXT)
		SetCanvasColor(DARK_CANVAS)
	ElseIf gtkTheme = THEME_NAME Then
		SetStartCenterColors(LIGHT_START_CENTER_BACKGROUND, LIGHT_START_CENTER_TEXT)
		SetCanvasColor(LIGHT_CANVAS)
	End If
End Sub

' Once per LibreOffice profile, and never in a run without windows (conversions from the
' command line, macros started by scripts) nor when the look is already on.
Function ShouldAskToEnable() As Boolean
	ShouldAskToEnable = False
	If FileExists(ProfileUrl(ASKED_FILE)) Then Exit Function
	If FileExists(UserDataUrl("ribbonize/" & LAUNCHER_SCRIPT)) Then Exit Function
	If Left(Environ("GTK_THEME"), Len(THEME_NAME)) = THEME_NAME Then Exit Function
	ShouldAskToEnable = IsInteractive()
End Function

Sub AskToEnable
	MarkAsked()
	If MsgBox(Localized("ask"), MSG_YES_NO_QUESTION, "Ribbonize") = ANSWER_YES Then
		EnableForCurrentUser()
		Restart()
	End If
End Sub

Sub MarkAsked
	WriteLines(ProfileUrl(ASKED_FILE), Array(""))
End Sub

' LibreOffice accepts its options with one dash or two.
Function IsInteractive() As Boolean
	Dim argument As Variant
	For Each argument In Split(ProcessFile("cmdline"), Chr(0))
		Do While Left(argument, 1) = "-"
			argument = Mid(argument, 2)
		Loop
		Select Case argument
			Case "headless", "invisible", "convert-to", "print-to-file", "pt", "p", "cat", "terminate_after_init"
				IsInteractive = False
				Exit Function
		End Select
		If Left(argument, 9) = "macro:///" Then
			IsInteractive = False
			Exit Function
		End If
	Next
	IsInteractive = True
End Function

' Closes LibreOffice and opens it again, with the look in its new state: restart.sh,
' started now, waits for this process to end. terminate() cannot tell whether closing
' was cancelled (it answers False when called from a button even when LibreOffice does
' close), so restart.sh gives up by itself if LibreOffice keeps running.
Sub Restart
	Dim command As String
	command = Argument(ConvertFromURL(ExtensionUrl() & "/launcher/restart.sh")) & " " & _
		Split(ProcessFile("stat"), " ")(0) & " "
	If FileExists(UserDataUrl("ribbonize/" & LAUNCHER_SCRIPT)) Then
		command = command & "sh " & Argument(ConvertFromURL(UserDataUrl("ribbonize/" & LAUNCHER_SCRIPT))) & " "
	End If
	Shell("sh", 0, command & Argument(ConvertFromURL(ProgramUrl() & "/soffice")), False)
	StarDesktop.terminate()
End Sub

' A file of /proc/self (this LibreOffice process), such as "cmdline" or "stat".
Function ProcessFile(name As String) As String
	ProcessFile = Join(ReadLines(ConvertToURL("/proc/self/" & name)), Chr(10))
End Function

' For Basic's Shell, which splits its parameters at spaces outside double quotes.
Function Argument(text As String) As String
	Argument = Chr(34) & text & Chr(34)
End Function

' For a shell script: between single quotes, with each quote inside written as '\''.
Function Quoted(text As String) As String
	Quoted = "'" & Join(Split(text, "'"), "'\''") & "'"
End Function

Function ProfileUrl(name As String) As String
	ProfileUrl = CreateUnoService("com.sun.star.util.PathSubstitution").substituteVariables("$(user)/" & name, True)
End Function

Function ProgramUrl() As String
	ProgramUrl = CreateUnoService("com.sun.star.util.PathSubstitution").substituteVariables("$(prog)", True)
End Function

' Returns the launchers and commands that were left untouched, one per line.
Function EnableForCurrentUser() As String
	Dim files As Object, appsUrl As String, scriptPath As String
	Dim app As Variant, systemEntry As String, userEntry As String, skipped As String
	files = CreateUnoService("com.sun.star.ucb.SimpleFileAccess")

	ReplaceFolder(ExtensionUrl() & "/theme/" & THEME_NAME, UserDataUrl("themes/" & THEME_NAME))
	ReplaceFolder(ExtensionUrl() & "/launcher", UserDataUrl("ribbonize"))
	scriptPath = ConvertFromURL(UserDataUrl("ribbonize/" & LAUNCHER_SCRIPT))

	appsUrl = UserDataUrl("applications")
	If Not files.exists(appsUrl) Then files.createFolder(appsUrl)
	For Each app In ThemedApps()
		systemEntry = SystemLauncherUrl(app)
		userEntry = appsUrl & "/libreoffice-" & app & ".desktop"
		If systemEntry <> "" Then
			If IsUserCustomized(userEntry) Then
				skipped = skipped & ConvertFromURL(userEntry) & Chr(10)
			Else
				WriteLines(userEntry, ThemedLauncher(ReadLines(systemEntry), scriptPath))
			End If
		End If
	Next
	skipped = skipped & WriteTerminalCommands()
	RefreshMenus()
	EnableForCurrentUser = skipped
End Function

' Returns the commands that were left untouched (not written by Ribbonize), one per line.
Function WriteTerminalCommands() As String
	Dim files As Object, binUrl As String, name As Variant, target As String, commandUrl As String
	Dim skipped As String, envScript As String
	files = CreateUnoService("com.sun.star.ucb.SimpleFileAccess")
	binUrl = UserBinUrl()
	If Not files.exists(binUrl) Then files.createFolder(binUrl)
	envScript = ConvertFromURL(UserDataUrl("ribbonize/ribbonize-env.sh"))
	For Each name In TerminalCommands()
		target = SystemCommandPath(name)
		commandUrl = binUrl & "/" & name
		If target <> "" Then
			If IsUserCommand(commandUrl) Then
				skipped = skipped & ConvertFromURL(commandUrl) & Chr(10)
			Else
				WriteLines(commandUrl, Array("#!/bin/sh", _
					COMMAND_MARK & ": opens LibreOffice with the Ribbon look (Ribbonize extension).", _
					". " & Quoted(envScript), _
					"exec " & Quoted(target) & " ""$@"""))
				Shell("chmod", 0, "+x " & Argument(ConvertFromURL(commandUrl)), True)
			End If
		End If
	Next
	WriteTerminalCommands = skipped
End Function

Function TerminalCommands() As Variant
	TerminalCommands = Array("libreoffice", "soffice", "lowriter", "localc", "loimpress", _
		"lodraw", "lomath", "lobase", "loweb", "lofromtemplate")
End Function

Function UserBinUrl() As String
	UserBinUrl = ConvertToURL(Environ("HOME") & "/.local/bin")
End Function

' The command further along the PATH, skipping ~/.local/bin.
Function SystemCommandPath(name As String) As String
	Dim dir As Variant, url As String
	For Each dir In Split(Environ("PATH"), ":")
		If dir <> "" Then
			If ConvertToURL(dir) <> UserBinUrl() Then
				url = ConvertToURL(dir & "/" & name)
				If FileExists(url) Then
					SystemCommandPath = ConvertFromURL(url)
					Exit Function
				End If
			End If
		End If
	Next
	SystemCommandPath = ""
End Function

Function IsUserCommand(url As String) As Boolean
	IsUserCommand = False
	If FileExists(url) Then IsUserCommand = Not FileHasLine(url, COMMAND_MARK)
End Function

Function FileHasLine(url As String, start As String) As Boolean
	Dim line As Variant
	For Each line In ReadLines(url)
		If Left(line, Len(start)) = start Then
			FileHasLine = True
			Exit Function
		End If
	Next
	FileHasLine = False
End Function

Sub DisableForCurrentUser
	Dim files As Object, app As Variant, userEntry As String, folder As Variant, name As Variant
	files = CreateUnoService("com.sun.star.ucb.SimpleFileAccess")
	For Each app In ThemedApps()
		userEntry = UserDataUrl("applications/libreoffice-" & app & ".desktop")
		If FileExists(userEntry) Then
			If IsRibbonizeLauncher(userEntry) Then files.kill(userEntry)
		End If
	Next
	For Each name In TerminalCommands()
		If FileExists(UserBinUrl() & "/" & name) Then
			If FileHasLine(UserBinUrl() & "/" & name, COMMAND_MARK) Then files.kill(UserBinUrl() & "/" & name)
		End If
	Next
	For Each folder In Array("themes/" & THEME_NAME, "ribbonize")
		If files.exists(UserDataUrl(folder)) Then files.kill(UserDataUrl(folder))
	Next
	ResetStartCenterColors()
	ResetCanvasColor()
	RefreshMenus()
End Sub

' They all run in one process, and the first one opened decides the look of the others.
Function ThemedApps() As Variant
	ThemedApps = Array("startcenter", "writer", "calc", "impress", "draw", "math", "base")
End Function

Function ExtensionUrl() As String
	Dim provider As Object
	provider = GetDefaultContext().getValueByName( _
		"/singletons/com.sun.star.deployment.PackageInformationProvider")
	ExtensionUrl = provider.getPackageLocation(EXTENSION_ID)
End Function

Function UserDataUrl(relativePath As String) As String
	Dim dir As String
	dir = Environ("XDG_DATA_HOME")
	If dir = "" Then dir = Environ("HOME") & "/.local/share"
	UserDataUrl = ConvertToURL(dir & "/" & relativePath)
End Function

Sub ReplaceFolder(sourceUrl As String, targetUrl As String)
	Dim files As Object, parentParts As Variant, parentUrl As String
	files = CreateUnoService("com.sun.star.ucb.SimpleFileAccess")
	parentParts = Split(targetUrl, "/")
	ReDim Preserve parentParts(UBound(parentParts) - 1)
	parentUrl = Join(parentParts, "/")
	If Not files.exists(parentUrl) Then files.createFolder(parentUrl)
	If files.exists(targetUrl) Then files.kill(targetUrl)
	files.copy(sourceUrl, targetUrl)
End Sub

Function SystemLauncherUrl(app As String) As String
	Dim dirs As String, dir As Variant, url As String
	dirs = Environ("XDG_DATA_DIRS")
	If dirs = "" Then dirs = "/usr/local/share:/usr/share"
	For Each dir In Split(dirs, ":")
		If dir <> "" Then
			url = ConvertToURL(dir & "/applications/libreoffice-" & app & ".desktop")
			If FileExists(url) Then
				SystemLauncherUrl = url
				Exit Function
			End If
		End If
	Next
	SystemLauncherUrl = ""
End Function

' Basic does not short-circuit And/Or, so existence is checked before reading.
Function IsUserCustomized(url As String) As Boolean
	IsUserCustomized = False
	If FileExists(url) Then IsUserCustomized = Not IsRibbonizeLauncher(url)
End Function

Function IsRibbonizeLauncher(url As String) As Boolean
	Dim line As Variant
	For Each line In ReadLines(url)
		If line = LAUNCHER_MARK Then
			IsRibbonizeLauncher = True
			Exit Function
		End If
	Next
	IsRibbonizeLauncher = False
End Function

Function ThemedLauncher(lines As Variant, scriptPath As String) As Variant
	Dim i As Long
	For i = LBound(lines) To UBound(lines)
		If Left(lines(i), 5) = "Exec=" Then
			lines(i) = "Exec=sh """ & scriptPath & """ " & Mid(lines(i), 6)
		ElseIf lines(i) = "[Desktop Entry]" Then
			lines(i) = lines(i) & Chr(10) & LAUNCHER_MARK
		End If
	Next
	ThemedLauncher = lines
End Function

Function ReadLines(url As String) As Variant
	Dim files As Object, reader As Object, lines() As String, count As Long
	files = CreateUnoService("com.sun.star.ucb.SimpleFileAccess")
	reader = CreateUnoService("com.sun.star.io.TextInputStream")
	reader.setInputStream(files.openFileRead(url))
	reader.setEncoding("UTF-8")
	count = 0
	Do While Not reader.isEOF()
		ReDim Preserve lines(count)
		lines(count) = reader.readLine()
		count = count + 1
	Loop
	reader.closeInput()
	ReadLines = lines
End Function

Sub WriteLines(url As String, lines As Variant)
	Dim files As Object, writer As Object, line As Variant
	files = CreateUnoService("com.sun.star.ucb.SimpleFileAccess")
	If files.exists(url) Then files.kill(url)
	writer = CreateUnoService("com.sun.star.io.TextOutputStream")
	writer.setOutputStream(files.openFileWrite(url))
	writer.setEncoding("UTF-8")
	For Each line In lines
		writer.writeString(line & Chr(10))
	Next
	writer.closeOutput()
End Sub

Function Settings(nodePath As String, writable As Boolean) As Object
	Dim provider As Object, args(0) As New com.sun.star.beans.PropertyValue, service As String
	provider = CreateUnoService("com.sun.star.configuration.ConfigurationProvider")
	args(0).Name = "nodepath"
	args(0).Value = nodePath
	service = "com.sun.star.configuration.ConfigurationAccess"
	If writable Then service = "com.sun.star.configuration.ConfigurationUpdateAccess"
	Settings = provider.createInstanceWithArguments(service, args())
End Function

Sub SetStartCenterColors(background As Long, text As Long)
	Dim startCenter As Object
	startCenter = Settings("/org.openoffice.Office.Common/Help/StartCenter", True)
	startCenter.StartCenterThumbnailsBackgroundColor = background
	startCenter.StartCenterThumbnailsTextColor = text
	startCenter.commitChanges()
End Sub

' The configuration group does not offer setPropertyToDefault, so the LibreOffice
' defaults are written back.
Sub ResetStartCenterColors
	SetStartCenterColors(LIBREOFFICE_START_CENTER_BACKGROUND, LIBREOFFICE_START_CENTER_TEXT)
End Sub

' Text from i18n/strings.json (module Translations) in the LibreOffice interface
' language: exact tag first ("pt-BR"), then the bare language ("pt"), then English.
Function Localized(key As String) As String
	Dim language As String, text As String
	language = InterfaceLanguage()
	If language <> "" Then
		text = TextIn(language, key)
		If text = "" Then text = TextIn(Split(language, "-")(0), key)
	End If
	If text = "" Then text = FallbackText(key)
	Localized = text
End Function

' Tag such as "pt-BR". An empty setting means the interface follows the system.
Function InterfaceLanguage() As String
	Dim language As String
	language = Settings("/org.openoffice.Office.Linguistic/General", False).UILocale
	If language = "" Then language = Settings("/org.openoffice.Setup/L10N", False).ooLocale
	If language = "" And Environ("LANG") <> "" Then language = Split(Environ("LANG"), ".")(0)
	If language <> "" Then language = Join(Split(language, "_"), "-")
	InterfaceLanguage = language
End Function

' The canvas color of the color scheme in use (Tools ▸ Options ▸ Application Colors).
Function CanvasSettings() As Object
	Dim scheme As String
	scheme = Settings("/org.openoffice.Office.UI/ColorScheme", False).CurrentColorScheme
	CanvasSettings = Settings("/org.openoffice.Office.UI/ColorScheme/ColorSchemes/" & _
		"org.openoffice.Office.UI:ColorScheme['" & scheme & "']/AppBackground", True)
End Function

Sub SetCanvasColor(color As Long)
	Dim canvas As Object
	canvas = CanvasSettings()
	canvas.Color = color
	canvas.commitChanges()
End Sub

' An empty color makes LibreOffice use its automatic canvas color again.
Sub ResetCanvasColor
	Dim canvas As Object
	canvas = CanvasSettings()
	canvas.Color = Empty
	canvas.commitChanges()
End Sub

' KDE and GNOME notice the launcher changes by themselves; this only speeds it up.
Sub RefreshMenus
	On Error Resume Next
	Shell("update-desktop-database", 0, """" & ConvertFromURL(UserDataUrl("applications")) & """", False)
	Shell("kbuildsycoca6", 0, "", False)
End Sub
