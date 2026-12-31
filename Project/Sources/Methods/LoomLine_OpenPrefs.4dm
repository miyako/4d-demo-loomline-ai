var $prefs : Object
$prefs:=cs.PreferencesService.new().load()
ALERT("Preferences ("+String($prefs.theme)+", "+String($prefs.appearance)+", "+String($prefs.density)+")\nFile: "+cs.PreferencesService.new().prefsFile.path)
