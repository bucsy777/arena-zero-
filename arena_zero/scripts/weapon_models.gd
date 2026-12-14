class_name WeaponModels
extends RefCounted
## High-detail weapon models. Barrel points to -Z, origin near the grip.
## The returned node has a "Muzzle" Marker3D child and meta "flash" (muzzle flash node).

static func build(id: String, hands: bool = false) -> Node3D:
	var root := Node3D.new()
	var steel := Mats.steel()
	var chrome := Mats.polymer(Color(1.45, 1.48, 1.55))
	var gunmetal := Mats.polymer(Color(0.76, 0.82, 0.92))
	var poly := Mats.polymer()
	var tan_poly := Mats.polymer(Color(1.48, 1.34, 1.04))
	var olive_poly := Mats.polymer(Color(0.85, 1.02, 0.78))
	var wood := Mats.wood(Color(0.82, 0.56, 0.36))
	var dark_wood := Mats.wood(Color(0.46, 0.28, 0.18))
	var muzzle_z := -0.25
	var muzzle_y := 0.04
	var rg := Vector3(0, -0.07, 0)
	var lg := Vector3(0, -0.03, -0.3)

	match id:
		"pistol":
			# Beveled slide + ejection port + top rib + slide serrations
			Kit.bevel_box(root, Vector3(0.046, 0.050, 0.220), Vector3(0, 0.045, -0.104), steel, Vector3.ZERO, 0.004)
			Kit.box(root, Vector3(0.049, 0.016, 0.145), Vector3(0, 0.052, -0.106), gunmetal)
			Kit.box(root, Vector3(0.028, 0.012, 0.175), Vector3(0, 0.073, -0.104), gunmetal)
			for s in 7:
				var sz := -0.012 - float(s) * 0.011
				Kit.box(root, Vector3(0.051, 0.026, 0.004), Vector3(0, 0.048, sz), poly)
				Kit.box(root, Vector3(0.051, 0.026, 0.004), Vector3(0, 0.048, sz - 0.135), poly)
			# Frame + accessory rail + trigger guard + curved trigger + safety lever + hammer
			Kit.bevel_box(root, Vector3(0.042, 0.038, 0.190), Vector3(0, 0.003, -0.094), poly, Vector3.ZERO, 0.003)
			Kit.box(root, Vector3(0.036, 0.012, 0.070), Vector3(0, -0.009, -0.158), gunmetal)
			Kit.rail_z(root, Vector3(0, -0.018, -0.158), 0.058, 0.036, 0.009, steel, chrome, 3)
			Kit.box(root, Vector3(0.030, 0.010, 0.066), Vector3(0, -0.030, -0.068), poly)
			Kit.box(root, Vector3(0.010, 0.024, 0.014), Vector3(0, -0.015, -0.045), chrome, Vector3(0, 0, 0))
			Kit.box(root, Vector3(0.046, 0.010, 0.018), Vector3(0, 0.024, -0.018), chrome)
			Kit.box(root, Vector3(0.016, 0.018, 0.016), Vector3(0, 0.034, 0.008), steel, Vector3(-28, 0, 0))
			# Ergonomic grip + textured panels + flared magwell + baseplate
			Kit.bevel_box(root, Vector3(0.044, 0.120, 0.066), Vector3(0, -0.070, 0.002), poly, Vector3(13, 0, 0), 0.004)
			Kit.bevel_box(root, Vector3(0.048, 0.090, 0.048), Vector3(0, -0.070, 0.004), tan_poly, Vector3(13, 0, 0), 0.003)
			Kit.box(root, Vector3(0.048, 0.016, 0.072), Vector3(0, -0.128, 0.016), steel, Vector3(13, 0, 0))
			# Night sights + fluted/threaded barrel + crown
			Kit.box(root, Vector3(0.034, 0.016, 0.016), Vector3(0, 0.079, -0.015), gunmetal)
			Kit.box(root, Vector3(0.008, 0.018, 0.014), Vector3(0, 0.079, -0.200), Mats.emissive(Color(0.2, 1.0, 0.55), 1.6))
			Kit.cyl(root, 0.013, 0.062, Vector3(0, 0.045, -0.225), chrome, true, false, 14)
			Kit.cyl(root, 0.015, 0.016, Vector3(0, 0.045, -0.248), steel, true, false, 14)
			muzzle_z = -0.258
			rg = Vector3(0, -0.062, 0.002)
			lg = Vector3(-0.022, -0.08, -0.025)

		"deagle":
			# Heavy desert magnum slide + top rail + ventilated barrel shroud + ports
			Kit.bevel_box(root, Vector3(0.056, 0.064, 0.280), Vector3(0, 0.048, -0.132), steel, Vector3.ZERO, 0.004)
			Kit.box(root, Vector3(0.060, 0.022, 0.205), Vector3(0, 0.052, -0.122), gunmetal)
			Kit.rail_z(root, Vector3(0, 0.085, -0.122), 0.195, 0.034, 0.015, gunmetal, chrome, 6)
			Kit.bevel_box(root, Vector3(0.050, 0.046, 0.225), Vector3(0, 0.004, -0.112), poly, Vector3.ZERO, 0.003)
			Kit.box(root, Vector3(0.036, 0.012, 0.078), Vector3(0, -0.035, -0.075), gunmetal)
			Kit.box(root, Vector3(0.012, 0.026, 0.016), Vector3(0, -0.017, -0.052), chrome)
			# Integral muzzle brake + glowing gas ports + heavy barrel
			Kit.bevel_box(root, Vector3(0.058, 0.056, 0.050), Vector3(0, 0.048, -0.288), gunmetal, Vector3.ZERO, 0.003)
			Kit.box(root, Vector3(0.062, 0.014, 0.010), Vector3(0, 0.052, -0.280), Mats.emissive(Color(1.0, 0.65, 0.15), 1.2))
			Kit.box(root, Vector3(0.062, 0.014, 0.010), Vector3(0, 0.052, -0.298), Mats.emissive(Color(1.0, 0.65, 0.15), 1.2))
			Kit.cyl(root, 0.015, 0.045, Vector3(0, 0.048, -0.298), chrome, true, false, 14)
			# Extended magnum grip + rubberized panels
			Kit.bevel_box(root, Vector3(0.050, 0.130, 0.076), Vector3(0, -0.074, 0.0), gunmetal, Vector3(14, 0, 0), 0.004)
			Kit.bevel_box(root, Vector3(0.054, 0.098, 0.054), Vector3(0, -0.074, 0.002), poly, Vector3(14, 0, 0), 0.003)
			muzzle_z = -0.322
			muzzle_y = 0.048
			rg = Vector3(0, -0.068, 0.0)
			lg = Vector3(-0.025, -0.085, -0.03)

		"smg":
			# Tactical SMG with beveled receiver, side charging handle, quad-rail, suppressor ribs, reflex sight
			Kit.bevel_box(root, Vector3(0.058, 0.076, 0.345), Vector3(0, 0.02, -0.172), gunmetal, Vector3.ZERO, 0.004)
			Kit.box(root, Vector3(0.062, 0.020, 0.165), Vector3(0, 0.026, -0.162), steel)
			Kit.box(root, Vector3(0.016, 0.018, 0.050), Vector3(0.036, 0.044, -0.222), chrome)
			Kit.rail_z(root, Vector3(0, 0.066, -0.222), 0.365, 0.036, 0.016, steel, poly, 8)
			# Ribbed suppressor + barrel tip
			Kit.cyl(root, 0.028, 0.19, Vector3(0, 0.028, -0.435), poly, true, false, 16)
			for sb in 4:
				Kit.cyl(root, 0.030, 0.012, Vector3(0, 0.028, -0.355 - float(sb) * 0.052), steel, true, false, 16)
			Kit.cyl(root, 0.013, 0.095, Vector3(0, 0.028, -0.545), chrome, true, false, 14)
			# Curved stick magazine + baseplate + trigger guard + grip
			Kit.bevel_box(root, Vector3(0.034, 0.19, 0.056), Vector3(0, -0.110, -0.205), poly, Vector3(-7, 0, 0), 0.003)
			Kit.box(root, Vector3(0.038, 0.018, 0.062), Vector3(0, -0.202, -0.218), steel, Vector3(-7, 0, 0))
			Kit.box(root, Vector3(0.036, 0.012, 0.078), Vector3(0, -0.034, -0.115), poly)
			Kit.bevel_box(root, Vector3(0.048, 0.110, 0.062), Vector3(0, -0.074, -0.04), tan_poly, Vector3(15, 0, 0), 0.003)
			# Folding stock + buttpad
			Kit.bevel_box(root, Vector3(0.042, 0.056, 0.215), Vector3(0, 0.012, 0.118), poly, Vector3.ZERO, 0.003)
			Kit.box(root, Vector3(0.050, 0.080, 0.024), Vector3(0, 0.010, 0.228), gunmetal)
			Kit.reflex_sight(root, Vector3(0, 0.075, -0.142), gunmetal, tan_poly, Color(1.0, 0.16, 0.1), 1.05)
			muzzle_z = -0.596
			muzzle_y = 0.028
			rg = Vector3(0, -0.1, -0.04)
			lg = Vector3(0, -0.025, -0.34)

		"shotgun":
			# Pump shotgun with heavy barrel, heatshield slots, mag tube, barrel clamp, grooved wood pump & stock
			Kit.cyl(root, 0.019, 0.75, Vector3(0, 0.038, -0.465), chrome, true, false, 14)
			Kit.box(root, Vector3(0.044, 0.018, 0.345), Vector3(0, 0.049, -0.525), gunmetal)
			for hs in 7:
				Kit.box(root, Vector3(0.032, 0.021, 0.012), Vector3(0, 0.049, -0.38 - float(hs) * 0.044), poly)
			Kit.cyl(root, 0.016, 0.59, Vector3(0, -0.004, -0.415), steel, true, false, 14)
			Kit.cyl(root, 0.024, 0.026, Vector3(0, 0.017, -0.715), gunmetal, false, false, 14)
			Kit.bevel_box(root, Vector3(0.060, 0.080, 0.255), Vector3(0, 0.02, -0.04), gunmetal, Vector3.ZERO, 0.004)
			Kit.box(root, Vector3(0.014, 0.024, 0.095), Vector3(0.034, 0.012, -0.03), tan_poly)
			# Grooved wood pump forend
			Kit.bevel_box(root, Vector3(0.058, 0.054, 0.225), Vector3(0, -0.012, -0.425), wood, Vector3.ZERO, 0.004)
			for r in 8:
				Kit.box(root, Vector3(0.062, 0.058, 0.008), Vector3(0, -0.012, -0.325 - float(r) * 0.026), dark_wood)
			# Wood stock & grip + thick recoil pad + tritium front bead
			Kit.bevel_box(root, Vector3(0.048, 0.110, 0.315), Vector3(0, -0.01, 0.242), wood, Vector3(-6, 0, 0), 0.004)
			Kit.bevel_box(root, Vector3(0.048, 0.110, 0.058), Vector3(0, -0.068, 0.06), dark_wood, Vector3(14, 0, 0), 0.003)
			Kit.box(root, Vector3(0.054, 0.116, 0.026), Vector3(0, -0.01, 0.408), poly)
			Kit.sphere(root, 0.010, Vector3(0, 0.063, -0.805), Mats.emissive(Color(1.0, 0.72, 0.2), 1.6), Vector3.ONE, 12, false)
			muzzle_z = -0.842
			muzzle_y = 0.038
			rg = Vector3(0, -0.07, 0.06)
			lg = Vector3(0, -0.012, -0.42)

		"rifle":
			# AK-pattern assault rifle: compact steel receiver, recognizable gas tube, wood furniture and curved magazine
			var ak_wood := Mats.wood(Color(0.94, 0.48, 0.22))
			Kit.bevel_box(root, Vector3(0.062, 0.092, 0.305), Vector3(0, 0.02, -0.10), gunmetal, Vector3.ZERO, 0.005)
			# Long barrel, front sight block and slotted muzzle brake
			Kit.cyl(root, 0.014, 0.56, Vector3(0, 0.035, -0.565), steel, true, false, 16)
			Kit.cyl(root, 0.024, 0.045, Vector3(0, 0.035, -0.688), gunmetal, false, false, 14)
			Kit.box(root, Vector3(0.030, 0.11, 0.034), Vector3(0, 0.065, -0.73), steel)
			Kit.box(root, Vector3(0.012, 0.055, 0.014), Vector3(0, 0.145, -0.73), chrome)
			Kit.cyl(root, 0.023, 0.045, Vector3(0, 0.035, -0.855), gunmetal, true, false, 14)
			Kit.box(root, Vector3(0.034, 0.008, 0.012), Vector3(0, 0.064, -0.86), steel)
			# Gas tube and classic wooden handguard, with narrow cooling grooves
			Kit.cyl(root, 0.018, 0.32, Vector3(0, 0.083, -0.44), steel, true, false, 12)
			Kit.bevel_box(root, Vector3(0.067, 0.070, 0.29), Vector3(0, 0.025, -0.435), ak_wood, Vector3.ZERO, 0.006)
			for groove in 4:
				Kit.box(root, Vector3(0.003, 0.035, 0.20), Vector3(-0.035 + float(groove) * 0.023, 0.025, -0.435), dark_wood)
			Kit.rail_z(root, Vector3(0, 0.087, -0.13), 0.20, 0.028, 0.012, steel, chrome, 4)
			# Curved magazine, grip and trigger guard
			Kit.bevel_box(root, Vector3(0.041, 0.205, 0.070), Vector3(0, -0.11, -0.13), gunmetal, Vector3(-14, 0, 0), 0.004)
			Kit.bevel_box(root, Vector3(0.043, 0.040, 0.076), Vector3(0, -0.203, -0.15), steel, Vector3(-14, 0, 0), 0.003)
			Kit.box(root, Vector3(0.038, 0.012, 0.080), Vector3(0, -0.034, -0.075), poly)
			Kit.bevel_box(root, Vector3(0.049, 0.11, 0.065), Vector3(0, -0.076, 0.0), ak_wood, Vector3(15, 0, 0), 0.004)
			# Fixed wooden shoulder stock and buttplate
			Kit.bevel_box(root, Vector3(0.054, 0.105, 0.32), Vector3(0, -0.005, 0.23), ak_wood, Vector3.ZERO, 0.006)
			Kit.box(root, Vector3(0.058, 0.116, 0.026), Vector3(0, -0.005, 0.39), gunmetal)
			# Raised tangent rear sight and charging handle
			Kit.box(root, Vector3(0.034, 0.024, 0.10), Vector3(0, 0.079, -0.20), steel)
			Kit.box(root, Vector3(0.016, 0.025, 0.045), Vector3(0.039, 0.04, -0.12), chrome)
			Kit.box(root, Vector3(0.046, 0.012, 0.014), Vector3(0, 0.10, -0.16), steel)
			muzzle_z = -0.89
			muzzle_y = 0.035
			rg = Vector3(0, -0.09, -0.02)
			lg = Vector3(0, -0.02, -0.42)

		"carbine":
			# Tactical carbine with monolithic rail, angled foregrip, reflex optic, crane stock
			Kit.bevel_box(root, Vector3(0.056, 0.082, 0.285), Vector3(0, 0.02, -0.10), gunmetal, Vector3.ZERO, 0.004)
			Kit.bevel_box(root, Vector3(0.052, 0.058, 0.305), Vector3(0, 0.025, -0.392), olive_poly, Vector3.ZERO, 0.003)
			Kit.rail_z(root, Vector3(0, 0.061, -0.28), 0.525, 0.032, 0.015, steel, chrome, 9)
			Kit.cyl(root, 0.014, 0.45, Vector3(0, 0.028, -0.545), chrome, true, false, 14)
			Kit.cyl(root, 0.020, 0.070, Vector3(0, 0.028, -0.768), steel, true, false, 14)
			# Angled foregrip + extended mag + crane stock
			Kit.bevel_box(root, Vector3(0.038, 0.050, 0.090), Vector3(0, -0.025, -0.442), poly, Vector3(24, 0, 0), 0.003)
			Kit.bevel_box(root, Vector3(0.036, 0.205, 0.062), Vector3(0, -0.114, -0.122), tan_poly, Vector3(-8, 0, 0), 0.003)
			Kit.bevel_box(root, Vector3(0.046, 0.108, 0.060), Vector3(0, -0.074, 0.0), poly, Vector3(14, 0, 0), 0.003)
			Kit.bevel_box(root, Vector3(0.054, 0.108, 0.215), Vector3(0, 0.004, 0.192), olive_poly, Vector3.ZERO, 0.004)
			Kit.box(root, Vector3(0.058, 0.116, 0.022), Vector3(0, 0.004, 0.300), gunmetal)
			Kit.reflex_sight(root, Vector3(0, 0.071, -0.15), steel, tan_poly, Color(0.2, 0.95, 1.0), 1.08)
			muzzle_z = -0.808
			muzzle_y = 0.028
			rg = Vector3(0, -0.088, -0.015)
			lg = Vector3(0, -0.036, -0.44)

		"sniper":
			# Long-range precision sniper rifle with fluted barrel, muzzle brake, bipod, high-power optic
			Kit.bevel_box(root, Vector3(0.060, 0.084, 0.345), Vector3(0, 0.02, -0.10), gunmetal, Vector3.ZERO, 0.004)
			Kit.box(root, Vector3(0.018, 0.018, 0.075), Vector3(0.040, 0.034, -0.04), chrome)
			Kit.cyl(root, 0.016, 0.77, Vector3(0, 0.036, -0.685), chrome, true, false, 16)
			Kit.bevel_box(root, Vector3(0.056, 0.066, 0.345), Vector3(0, 0.016, -0.422), tan_poly, Vector3.ZERO, 0.004)
			Kit.rail_z(root, Vector3(0, 0.063, -0.22), 0.365, 0.034, 0.015, steel, chrome, 7)
			# Multi-baffle muzzle brake + bipod legs + precision stock
			Kit.bevel_box(root, Vector3(0.046, 0.036, 0.090), Vector3(0, 0.036, -1.075), steel, Vector3.ZERO, 0.003)
			Kit.box(root, Vector3(0.050, 0.012, 0.014), Vector3(0, 0.036, -1.060), chrome)
			Kit.box(root, Vector3(0.050, 0.012, 0.014), Vector3(0, 0.036, -1.090), chrome)
			Kit.cyl(root, 0.009, 0.23, Vector3(-0.034, -0.026, -0.645), steel, true, false, 10)
			Kit.cyl(root, 0.009, 0.23, Vector3(0.034, -0.026, -0.645), steel, true, false, 10)
			Kit.bevel_box(root, Vector3(0.036, 0.125, 0.072), Vector3(0, -0.074, -0.142), poly, Vector3(-6, 0, 0), 0.003)
			Kit.bevel_box(root, Vector3(0.046, 0.108, 0.058), Vector3(0, -0.074, 0.01), tan_poly, Vector3(14, 0, 0), 0.003)
			Kit.bevel_box(root, Vector3(0.054, 0.118, 0.365), Vector3(0, -0.008, 0.252), tan_poly, Vector3.ZERO, 0.004)
			Kit.box(root, Vector3(0.058, 0.128, 0.026), Vector3(0, -0.008, 0.438), gunmetal)
			# High-power scope
			Kit.cyl(root, 0.025, 0.265, Vector3(0, 0.109, -0.14), gunmetal, true, false, 16)
			Kit.cyl(root, 0.035, 0.058, Vector3(0, 0.109, -0.268), steel, true, false, 16)
			Kit.cyl(root, 0.031, 0.048, Vector3(0, 0.109, -0.01), steel, true, false, 16)
			Kit.box(root, Vector3(0.026, 0.036, 0.026), Vector3(0, 0.075, -0.21), steel)
			Kit.box(root, Vector3(0.026, 0.036, 0.026), Vector3(0, 0.075, -0.07), steel)
			muzzle_z = -1.128
			muzzle_y = 0.036
			rg = Vector3(0, -0.088, 0.0)
			lg = Vector3(0, -0.022, -0.45)

		"lmg":
			# Heavy support LMG with large ammo drum, heavy barrel, carry handle, ribbed stock
			Kit.bevel_box(root, Vector3(0.074, 0.098, 0.365), Vector3(0, 0.022, -0.12), gunmetal, Vector3.ZERO, 0.004)
			Kit.bevel_box(root, Vector3(0.066, 0.074, 0.345), Vector3(0, 0.024, -0.442), poly, Vector3.ZERO, 0.004)
			Kit.cyl(root, 0.020, 0.63, Vector3(0, 0.034, -0.665), chrome, true, false, 16)
			Kit.cyl(root, 0.026, 0.090, Vector3(0, 0.034, -0.985), gunmetal, true, false, 16)
			Kit.box(root, Vector3(0.022, 0.038, 0.245), Vector3(0, 0.089, -0.14), steel)
			Kit.box(root, Vector3(0.022, 0.016, 0.245), Vector3(0, 0.106, -0.14), poly)
			# Drum magazine + latch + grip + heavy stock
			Kit.cyl(root, 0.064, 0.130, Vector3(0, -0.105, -0.16), gunmetal, false, false, 18)
			Kit.box(root, Vector3(0.126, 0.020, 0.146), Vector3(0, -0.035, -0.16), chrome)
			Kit.bevel_box(root, Vector3(0.050, 0.114, 0.064), Vector3(0, -0.082, 0.02), poly, Vector3(15, 0, 0), 0.003)
			Kit.bevel_box(root, Vector3(0.058, 0.118, 0.285), Vector3(0, 0.002, 0.212), poly, Vector3(-4, 0, 0), 0.004)
			Kit.box(root, Vector3(0.064, 0.128, 0.026), Vector3(0, 0.002, 0.355), steel)
			muzzle_z = -1.038
			muzzle_y = 0.034
			rg = Vector3(0, -0.095, 0.01)
			lg = Vector3(0, -0.024, -0.46)

	if hands:
		_add_hands(root, rg, lg)

	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, muzzle_y, muzzle_z)
	root.add_child(muzzle)

	var flash := Node3D.new()
	flash.position = Vector3(0, muzzle_y, muzzle_z - 0.04)
	flash.visible = false
	root.add_child(flash)
	var fmat := Mats.emissive(Color(1.0, 0.8, 0.35), 3.0)
	Kit.sphere(flash, 0.045, Vector3.ZERO, fmat, Vector3(1, 1, 2.4), 12, false)
	Kit.box(flash, Vector3(0.12, 0.009, 0.01), Vector3.ZERO, fmat, Vector3.ZERO, false)
	Kit.box(flash, Vector3(0.009, 0.12, 0.01), Vector3.ZERO, fmat, Vector3.ZERO, false)
	if hands and GameState.high_quality:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.75, 0.4)
		light.light_energy = 2.4
		light.omni_range = 6.5
		light.shadow_enabled = false
		flash.add_child(light)
	root.set_meta("flash", flash)
	return root

static func _add_hands(root: Node3D, rg: Vector3, lg: Vector3) -> void:
	var glove := Mats.polymer()
	var knuckle := Mats.polymer(Color(1.50, 1.36, 1.08))
	var cuff := Mats.steel()
	var sleeve := Mats.camo()
	var skin := Mats.skin()
	# Right hand + fingers + cuff + tapered sleeve
	Kit.bevel_box(root, Vector3(0.074, 0.078, 0.096), rg, glove, Vector3.ZERO, 0.003, false)
	Kit.box(root, Vector3(0.070, 0.022, 0.026), rg + Vector3(0.0, 0.016, -0.038), knuckle, Vector3.ZERO, false)
	for fg in 3:
		Kit.box(root, Vector3(0.018, 0.022, 0.036), rg + Vector3(-0.020 + float(fg) * 0.020, -0.022, -0.052), glove, Vector3(12, 0, 0), false)
	Kit.box(root, Vector3(0.056, 0.022, 0.052), rg + Vector3(0.0, 0.046, 0.0), skin, Vector3.ZERO, false)
	Kit.box(root, Vector3(0.086, 0.086, 0.036), rg + Vector3(0.03, -0.035, 0.08), cuff, Vector3(18, 10, 0), false)
	Kit.cyl(root, 0.048, 0.42, rg + Vector3(0.05, -0.06, 0.27), sleeve, true, false, 12, 0.062)
	# Left hand + fingers + cuff + tapered sleeve
	Kit.bevel_box(root, Vector3(0.078, 0.074, 0.106), lg, glove, Vector3.ZERO, 0.003, false)
	Kit.box(root, Vector3(0.074, 0.022, 0.026), lg + Vector3(0.0, 0.016, -0.042), knuckle, Vector3.ZERO, false)
	for fg in 3:
		Kit.box(root, Vector3(0.019, 0.020, 0.038), lg + Vector3(-0.022 + float(fg) * 0.022, -0.020, -0.056), glove, Vector3(10, 0, 0), false)
	Kit.box(root, Vector3(0.062, 0.022, 0.062), lg + Vector3(0.0, 0.042, 0.0), skin, Vector3.ZERO, false)
	Kit.box(root, Vector3(0.086, 0.086, 0.036), lg + Vector3(-0.06, -0.065, 0.11), cuff, Vector3(22, -16, 0), false)
	Kit.cyl(root, 0.048, 0.45, lg + Vector3(-0.1, -0.1, 0.3), sleeve, true, false, 12, 0.062)
