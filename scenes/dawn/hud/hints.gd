extends Object

const Night := preload("../night.gd")
const Abilities := preload("../troll/abilities.gd")
const Effects := preload("../troll/effects.gd")

static func troll(night: Night) -> String:
	var local := night.actors[Night.TROLL]
	if local.action == &"stoop":
		return TranslationServer.translate("Entangled  ·  Stand up in %.1fs") % ((1.0 - local.phase) * Night.BOW_TIME)
	if night.struggle > 0:
		return TranslationServer.translate("The sack is moving!")
	if not night.sack.is_empty() and local.action != &"stash":
		return TranslationServer.translate("Sack full  ·  Carry the gnome to your pen")
	if night.sniff > 0.0 and night.sniff <= Night.SCENT_DURATION:
		var strength := night.bearing.length()
		return TranslationServer.translate("A strong scent, very close" if strength > 0.9 else "A scent, a few steps away" if strength > 0.5 else "A faint scent, far off" if strength > 0.0 else "No settled scent")
	if night.kind == Abilities.ELDER and local.cooldown <= 0 and night.scented():
		return TranslationServer.translate("Someone sat still too long  ·  Stand still and press F")
	return ""

static func gnome(night: Night, slot: int, effects: Effects, warned: bool) -> String:
	var local := night.actors[slot]
	if local.home:
		return TranslationServer.translate("You made it home  ·  Click to watch a friend")
	if local.captive:
		return TranslationServer.translate("F  ·  Wriggle to slow the troll")
	if local.caged:
		return TranslationServer.translate("Hold E  ·  Pick the lock" if night.actors[Night.TROLL].pos.distance_to(Night.Map.DEN) > Night.LOCK_WATCH else "The troll is watching the lock")
	if effects.dazed(slot):
		return TranslationServer.translate("Knocked down by the landing!")
	if local.action == &"stun":
		return TranslationServer.translate("Shaken out!")
	if local.action == &"sneeze":
		return TranslationServer.translate("Achoo!")
	if local.action == &"pose":
		return TranslationServer.translate("Hold your nerve") if local.nerve < 1.0 else TranslationServer.translate("Frozen  ·  Just another garden gnome")
	if local.target == Night.RESCUE:
		return TranslationServer.translate("Hold E  ·  Untie the sack")
	if local.target == Night.PEN:
		return TranslationServer.translate("Hold E  ·  Open the cage")
	if local.target == Night.LAMP:
		return TranslationServer.translate("Hold E  ·  Feed the lamp")
	if local.target >= Night.GATE:
		return TranslationServer.translate("Hold E  ·  Open the door")
	if local.action == &"plant":
		return TranslationServer.translate("Setting the snare…")
	if night.sack_low():
		return TranslationServer.translate("Get behind the troll and hold E")
	if night.paths.tunnel(local.pos):
		return TranslationServer.translate("Out of air!") if local.dust >= Night.BREATH else TranslationServer.translate("Air left  ·  %ds") % ceili(Night.BREATH - local.dust)
	if effects.shaken(slot):
		return TranslationServer.translate("The roar shook you out of hiding")
	if local.still_for > Night.SCENT_AGE - 1.5 and night.kind == Abilities.ELDER:
		return TranslationServer.translate("The troll can smell you  ·  Move on")
	if night.vine_armed():
		return TranslationServer.translate("Lure the troll into the snare")
	if not night.sack.is_empty() and night.can_plant(local):
		return TranslationServer.translate("Q  ·  Set a snare")
	if warned and local.pos.distance_to(night.actors[Night.TROLL].pos) < Night.NERVE_RANGE * 1.5:
		return TranslationServer.translate("Hold Ctrl  ·  Freeze like a statue")
	return ""
