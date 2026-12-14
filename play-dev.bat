@echo off
rem Same as play.bat but with developer timing mode on (logs to user://timing)
call "%~dp0play.bat" res://scenes/main.tscn -- --dev
