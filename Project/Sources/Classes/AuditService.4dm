Class constructor()

Function record($entityName : Text; $entityID : Integer; $actionName : Text; $actorName : Text; $detailText : Text) : Object
	var $entry : cs.AuditLogsEntity
	var $status : Object
	$entry:=ds.AuditLogs.new()
	$entry.entityName:=$entityName
	$entry.entityID:=$entityID
	$entry.actionName:=$actionName
	$entry.actorName:=($actorName#"") ? $actorName : "system"
	$entry.occurredAt:=Timestamp
	$entry.detailText:=$detailText
	$status:=$entry.save()
	return $status
