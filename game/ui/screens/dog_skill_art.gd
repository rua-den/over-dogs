extends RefCounted
## Visual vocabulary only. Combat, cast frequency and progression come from the dog.
const BY_KIND := {
	"brace": preload("res://ui/icons/paws.svg"),
	"guard": preload("res://ui/icons/void_skills/icon_shield_physical.svg"),
	"herd": preload("res://ui/icons/void_skills/skill_gloves_active.png"),
	"aura": preload("res://ui/icons/void_skills/attr_vit.png"),
	"nip": preload("res://ui/icons/void_skills/skill_dagger_active.png"),
	"dig": preload("res://ui/icons/void_skills/skill_dagger_passive.png"),
	"leap": preload("res://ui/icons/void_skills/attr_agi.png"),
	"bark": preload("res://ui/icons/void_skills/skill_slingshot_active.png"),
	"mark": preload("res://ui/icons/void_skills/icon_wave.svg"),
	"trick": preload("res://ui/icons/void_skills/skill_wand_active.png"),
	"howl": preload("res://ui/icons/void_skills/role_active.png"),
	"nap": preload("res://ui/icons/void_skills/hp.png"),
	"zoom": preload("res://ui/icons/void_skills/speed.png"),
}
## Generic progression state uses the current OverDogs family; skill identity art above remains unchanged.
const LOCK := preload("res://ui/icons/lock.svg")
