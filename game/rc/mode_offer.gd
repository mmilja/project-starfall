extends RefCounted

const Session:=preload("res://profile/normal_campaign_session.gd")
const Sortie:=preload("res://combat/sortie.gd")
const Expert:=preload("res://profile/expert_journey.gd")
const Bullet:=preload("res://profile/bullet_hell_journey.gd")

static func attach(candidate:Node,store:Node)->bool:
	var scene:=candidate as Sortie
	if scene==null or scene._core_record_probe_store!=store or not scene._victory_saved or scene._normal_campaign==null or scene.sector_id!=Session.CHAIN.back():return false
	var normal:=scene._normal_campaign
	var parent:=scene.get_node("%RetryButton").get_parent()
	if parent.has_node("StartExpertBriefing") and parent.has_node("StartBulletHellBriefing"):return true
	if normal.attest_live_completion(store).is_empty():return false
	if not parent.has_node("StartExpertBriefing"):Expert.offer_campaign(scene,store,normal)
	if not parent.has_node("StartBulletHellBriefing"):
		if preload("res://rc/private_scope.gd").integrated_store(store):load("res://profile/full_bullet_journey.gd").offer_after_parent(scene,store,"bullet_campaign")
		else:Bullet.offer_from_normal(scene,store,normal)
	return parent.has_node("StartExpertBriefing") and parent.has_node("StartBulletHellBriefing")
