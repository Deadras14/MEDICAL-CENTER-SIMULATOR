class_name EmployeeSkillData
extends Resource
## Fictional employee experience and skill progression levels (BEGINNER -> INTERMEDIATE -> EXPERIENCED -> ADVANCED).

enum SkillTier {
	BEGINNER,
	INTERMEDIATE,
	EXPERIENCED,
	ADVANCED,
}

const XP_THRESHOLDS: Array[int] = [0, 100, 300, 700]


static func get_tier_for_xp(xp: int) -> SkillTier:
	if xp >= XP_THRESHOLDS[3]:
		return SkillTier.ADVANCED
	if xp >= XP_THRESHOLDS[2]:
		return SkillTier.EXPERIENCED
	if xp >= XP_THRESHOLDS[1]:
		return SkillTier.INTERMEDIATE
	return SkillTier.BEGINNER


static func get_tier_name(xp: int) -> String:
	return SkillTier.keys()[int(get_tier_for_xp(xp))]
