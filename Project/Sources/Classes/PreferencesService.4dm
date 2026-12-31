Class constructor()
	This.prefsFile:=This._resolvePrefsFile()

Function _resolvePrefsFile() : 4D.File
	var $folder : 4D.Folder
	$folder:=Folder(fk data folder).folder("userPreferences")
	If (Not($folder.exists))
		$folder.create()
	End if 
	return $folder.file("loomline_prefs.json")

Function defaults() : Object
	return {appearance: "system"; theme: "Atelier Linen"; accentHex: "#B85C38"; density: "comfortable"; landingView: "orderBook"; savedSearches: []}

Function load() : Object
	var $prefs : Object
	var $key : Text
	var $def : Object
	$def:=This.defaults()
	If (This.prefsFile.exists)
		Try
			$prefs:=JSON Parse(This.prefsFile.getText())
		Catch
			$prefs:=OB Copy($def)
		End try
	Else 
		$prefs:=OB Copy($def)
	End if 
	If ($prefs=Null)
		$prefs:=OB Copy($def)
	End if 
	For each ($key; $def)
		If ($prefs[$key]=Null)
			$prefs[$key]:=$def[$key]
		End if 
	End for each 
	return $prefs

Function save($prefs : Object) : Object
	var $toWrite : Object
	$toWrite:=OB Copy(This.defaults())
	If ($prefs#Null)
		var $key : Text
		For each ($key; $prefs)
			$toWrite[$key]:=$prefs[$key]
		End for each 
	End if 
	This.prefsFile.setText(JSON Stringify($toWrite; *))
	return {success: True; path: This.prefsFile.path; prefs: $toWrite}
