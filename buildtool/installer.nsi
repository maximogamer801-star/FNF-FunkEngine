!ifndef APP_EXE
	!error "APP_EXE must point to the compiled Haxe application."
!endif
!ifndef LIME_NDLL
	!error "LIME_NDLL must point to Lime's native runtime."
!endif
!ifndef OUTPUT_EXE
	!error "OUTPUT_EXE must point to the output executable."
!endif

Name "Funk Engine Installer"
OutFile "${OUTPUT_EXE}"
RequestExecutionLevel user
SilentInstall silent
SetCompressor /SOLID lzma

Section
	SetOutPath "$PLUGINSDIR"
	File "${APP_EXE}"
	File "${LIME_NDLL}"
	ExecWait '"$PLUGINSDIR\FunkEngineInstallerApp.exe"'
SectionEnd
