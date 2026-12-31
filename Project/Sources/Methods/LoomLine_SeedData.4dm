var $res : Object
$res:=cs.SeedService.new().seedIfEmpty()
ALERT("Seed result: "+JSON Stringify($res))
