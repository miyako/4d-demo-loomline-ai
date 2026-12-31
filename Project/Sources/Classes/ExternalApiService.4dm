Class constructor()

Function _getCached($cacheKey : Text) : cs.ExternalCacheEntity
	return ds.ExternalCache.query("cacheKey = :1"; $cacheKey).first()

Function _storeCache($cacheKey : Text; $provider : Text; $url : Text; $httpStatus : Integer; $payload : Object; $provenance : Text)
	var $rec : cs.ExternalCacheEntity
	$rec:=ds.ExternalCache.query("cacheKey = :1"; $cacheKey).first()
	If ($rec=Null)
		$rec:=ds.ExternalCache.new()
		$rec.cacheKey:=$cacheKey
	End if 
	$rec.providerName:=$provider
	$rec.endpointUrl:=$url
	$rec.httpStatus:=$httpStatus
	$rec.fetchedAt:=Timestamp
	$rec.expiresAt:=Timestamp
	$rec.payloadJson:=$payload
	$rec.provenanceNote:=$provenance
	$rec.save()

Function fetchFxRate($targetCurrency : Text) : Object
	var $cur : Text
	var $cacheKey : Text
	var $url : Text
	var $req : 4D.HTTPRequest
	var $parsed : Object
	var $rate : Real
	var $cached : cs.ExternalCacheEntity
	$cur:=Uppercase($targetCurrency)
	If ($cur="") | ($cur="GBP")
		return {success: True; currency: "GBP"; rate: 1; provenance: "base-currency"; isLive: False; fetchedAt: Timestamp}
	End if 
	$cacheKey:="frankfurter:GBP:"+$cur
	$url:="https://api.frankfurter.app/latest?from=GBP&to="+$cur

	Try
		$req:=4D.HTTPRequest.new($url; {timeout: 5})
		$req.wait()
		If ($req.response#Null) && ($req.response.status=200) && ($req.response.body#Null)
			$parsed:=$req.response.body
			If (Value type($parsed)=Is text)
				$parsed:=JSON Parse($parsed)
			End if 
			If ($parsed#Null) && ($parsed.rates#Null) && ($parsed.rates[$cur]#Null)
				$rate:=Num($parsed.rates[$cur])
				If ($rate>0)
					This._storeCache($cacheKey; "Frankfurter"; $url; 200; {rate: $rate; currency: $cur; date: String($parsed.date)}; "live")
					return {success: True; currency: $cur; rate: $rate; provenance: "live"; isLive: True; endpoint: $url; fetchedAt: Timestamp}
				End if 
			End if 
		End if 
	Catch
	End try

	$cached:=This._getCached($cacheKey)
	If ($cached#Null) && ($cached.payloadJson#Null) && (Num($cached.payloadJson.rate)>0)
		return {success: True; currency: $cur; rate: Num($cached.payloadJson.rate); provenance: "cached"; isLive: False; endpoint: $url; fetchedAt: String($cached.fetchedAt)}
	End if 
	return {success: False; currency: $cur; rate: 1; provenance: "offline-fallback"; isLive: False; endpoint: $url; fetchedAt: Timestamp; error: "unavailable"}

Function fetchPublicHolidays($year : Integer; $countryCode : Text) : Object
	var $cc : Text
	var $cacheKey : Text
	var $url : Text
	var $req : 4D.HTTPRequest
	var $arr : Collection
	var $dates : Collection
	var $item : Object
	var $cached : cs.ExternalCacheEntity
	$cc:=Uppercase(($countryCode#"") ? $countryCode : "GB")
	$cacheKey:="nager:"+$cc+":"+String($year)
	$url:="https://date.nager.at/api/v3/PublicHolidays/"+String($year)+"/"+$cc

	Try
		$req:=4D.HTTPRequest.new($url; {timeout: 5})
		$req.wait()
		If ($req.response#Null) && ($req.response.status=200) && ($req.response.body#Null)
			$arr:=(Value type($req.response.body)=Is collection) ? $req.response.body : JSON Parse(String($req.response.body))
			If ($arr#Null)
				$dates:=[]
				For each ($item; $arr)
					If ($item.date#Null)
						$dates.push(String($item.date))
					End if 
				End for each 
				This._storeCache($cacheKey; "Nager.Date"; $url; 200; {dates: $dates; count: $dates.length}; "live")
				return {success: True; countryCode: $cc; year: $year; dates: $dates; provenance: "live"; isLive: True; endpoint: $url}
			End if 
		End if 
	Catch
	End try

	$cached:=This._getCached($cacheKey)
	If ($cached#Null) && ($cached.payloadJson#Null) && ($cached.payloadJson.dates#Null)
		return {success: True; countryCode: $cc; year: $year; dates: $cached.payloadJson.dates; provenance: "cached"; isLive: False; endpoint: $url}
	End if 
	return {success: False; countryCode: $cc; year: $year; dates: []; provenance: "offline-fallback"; isLive: False; endpoint: $url}

Function fetchWorkshopClimate($lat : Real; $lon : Real) : Object
	var $cacheKey : Text
	var $url : Text
	var $req : 4D.HTTPRequest
	var $parsed : Object
	var $cur : Object
	var $cached : cs.ExternalCacheEntity
	$cacheKey:="openmeteo:"+String(Round($lat; 2))+":"+String(Round($lon; 2))
	$url:="https://api.open-meteo.com/v1/forecast?latitude="+String($lat)+"&longitude="+String($lon)+"&current=temperature_2m,relative_humidity_2m"

	Try
		$req:=4D.HTTPRequest.new($url; {timeout: 5})
		$req.wait()
		If ($req.response#Null) && ($req.response.status=200) && ($req.response.body#Null)
			$parsed:=(Value type($req.response.body)=Is object) ? $req.response.body : JSON Parse(String($req.response.body))
			If ($parsed#Null) && ($parsed.current#Null)
				$cur:=$parsed.current
				If (Num($cur.relative_humidity_2m)>=0) && (Num($cur.relative_humidity_2m)<=100)
					This._storeCache($cacheKey; "Open-Meteo"; $url; 200; {temperatureC: Num($cur.temperature_2m); humidityPct: Num($cur.relative_humidity_2m)}; "live")
					return {success: True; temperatureC: Num($cur.temperature_2m); humidityPct: Num($cur.relative_humidity_2m); provenance: "live"; isLive: True; endpoint: $url}
				End if 
			End if 
		End if 
	Catch
	End try

	$cached:=This._getCached($cacheKey)
	If ($cached#Null) && ($cached.payloadJson#Null)
		return {success: True; temperatureC: Num($cached.payloadJson.temperatureC); humidityPct: Num($cached.payloadJson.humidityPct); provenance: "cached"; isLive: False; endpoint: $url}
	End if 
	return {success: False; temperatureC: 0; humidityPct: 0; provenance: "offline-fallback"; isLive: False; endpoint: $url}

Function parseFxResponse($jsonText : Text; $targetCurrency : Text) : Object
	var $parsed : Object
	var $cur : Text
	var $rate : Real
	$cur:=Uppercase($targetCurrency)
	Try
		$parsed:=JSON Parse($jsonText)
	Catch
		return {valid: False; error: "invalid_json"}
	End try
	If ($parsed=Null) || ($parsed.rates=Null) || ($parsed.rates[$cur]=Null)
		return {valid: False; error: "missing_rate"}
	End if 
	$rate:=Num($parsed.rates[$cur])
	If ($rate<=0)
		return {valid: False; error: "non_positive_rate"}
	End if 
	return {valid: True; currency: $cur; rate: $rate; date: String($parsed.date)}
