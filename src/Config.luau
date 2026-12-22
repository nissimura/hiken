local range, speed = 240, 168
return table.freeze({
	Damage = 60,
	Cooldown = 8,
	Range = range,
	Speed = speed,
	FlameRadius = 42,
	MaxSize = 18,
	Radius = 20,
	Knockback = 65,
	BurnDamage = 5,
	BurnDuration = 3,
	Windup = 1.3,
	StreamDuration = range / speed + 0.27,
	ViewDistance = 300,
})
