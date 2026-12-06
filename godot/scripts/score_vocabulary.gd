extends RefCounted

## Original, dry synthesis patches and their stereo returns. Each recipe describes
## the excitation itself; the score director decides when it belongs at the table.
const RATE := 24000
const CACHE_LIMIT := 144
const FAMILIES := {
	"pop": ["air_pocket","rubber_stamp","twin_bubbles","reed_snap"],
	"metal": ["nickel_edge","chip_stack","ratchet_tooth","steel_washer"],
	"impact": ["coil_driver","capacitor_punch","rectifier","arc_latch"],
	"multiply": ["split_beam","voltage_doubler","fan_out","pressure_gate"],
	"retrigger": ["echo_key","spring_return","quaver","switchback"],
	"special": ["cut_glass","prism","silver_filament","ice_crackle"],
	"accumulation": ["odometer","escapement","token_chute","flywheel"],
	"milestone": ["transformer","iron_plate","counterweight","pressure_wave"],
	"riser": ["coil_wind","white_arc","octave_lift","ignition_train"],
	"release": ["breaker_trip","vault_burst","corona","power_down"],
	"occult": ["reverse_shadow","crossed_carrier","missing_beat","undertow"]
}
static var cache := {}
static var recent: Array[String] = []

var energy: float
var motion: float
var time_scale := 1.0
var pitch_scale := 1.0
var spread := 1.0
var rng := RandomNumberGenerator.new()
var left := PackedFloat32Array()
var right := PackedFloat32Array()

static func sound(id: String, intensity := .5, modulation := .5, wet := .5) -> AudioStreamWAV:
	var band := clampi(roundi(intensity*4),0,4)
	var movement := clampi(roundi(modulation*8),0,8)
	var send := clampi(roundi(wet*8),0,8)
	var key := "%s/%d/%d/%d" % [id,band,movement,send]
	if cache.has(key):
		recent.erase(key)
		recent.append(key)
		return cache[key]
	var patch := new()
	patch.energy = band*.25
	patch.motion = movement*.125
	patch.rng.seed = id.hash()
	patch.voicing(id)
	if not patch.compose(id):
		push_error("Unknown scoring sound: "+id)
		return null
	var stream: AudioStreamWAV = patch.finish(send*.125)
	if recent.size() >= CACHE_LIMIT: cache.erase(recent.pop_front())
	cache[key] = stream
	recent.append(key)
	return stream

# Each family occupies its own space as the jackpot grows. The counter runs
# faster, the metal sustains, and the low punctuation grows deeper.
func voicing(id: String) -> void:
	for family in FAMILIES:
		if not id in FAMILIES[family]: continue
		match family:
			"pop":
				time_scale = lerpf(1.07,.81,energy)
				pitch_scale = lerpf(.89,1.16,energy)
			"metal","special":
				time_scale = lerpf(.85,1.35,energy)
				spread = lerpf(.74,1.16,energy)
			"impact","milestone":
				pitch_scale = lerpf(1.10,.80,energy)
				time_scale = lerpf(.90,1.16,energy)
			"retrigger","accumulation":
				time_scale = lerpf(1.12,.71,energy)
				pitch_scale = lerpf(.96,1.13,energy)
			"riser","multiply":
				spread = lerpf(.65,1.18,energy)
				pitch_scale = lerpf(.91,1.13,energy)
			"release":
				time_scale = lerpf(.87,1.21,energy)
				spread = lerpf(.68,1.16,energy)
			"occult":
				pitch_scale = lerpf(1.07,.87,energy)
				time_scale = lerpf(.98,1.2,energy)
		return

func reserve(end: int) -> void:
	if end > left.size():
		left.resize(end)
		right.resize(end)

# Swept oscillator. Curvature, gates and synthesis type are chosen by the
# recipe. Stereo motion is applied at excitation time, before the feedback taps.
func tone(at: float, span: float, f0: float, f1: float, amp: float, shape: String = "sine", bend := 1.0, decay := 1.0, pan := 0.0, attack := .002) -> void:
	at *= time_scale
	span *= time_scale
	f0 *= pitch_scale
	f1 *= pitch_scale
	pan = clampf(pan*spread,-1,1)
	# Zero motion keeps the bare contour. Higher settings bend through the
	# same endpoints more sharply, including on otherwise pure pops.
	bend *= lerpf(1.33,.74,motion)
	var start := roundi(at*RATE)
	var n := maxi(2,roundi(span*RATE))
	reserve(start+n)
	var phase := 0.0
	var left_gain := sqrt(.5-.46*pan)
	var right_gain := sqrt(.5+.46*pan)
	var depth := .55+motion*2.5
	for j in n:
		var x := j/float(n)
		var t := j/float(RATE)
		var hz := lerpf(f0,f1,pow(x,bend))
		phase += TAU*hz/RATE
		var v := sin(phase)
		match shape:
			"fm": v = sin(phase+depth*(1.0-.7*x)*sin(phase*2.73))
			"ring": v *= sin(phase*1.414 + .8*motion*sin(24*t))
			"buzz": v = tanh((2.0+motion)*v+.6*sin(phase*2))
			"pwm":
				var width := .325+.115*sin(TAU*t*(8+12*motion))
				# Truncated Fourier pulse; suppress harmonics beyond local Nyquist.
				v = 0.0
				for h in range(1,mini(7,int(.45*RATE/hz))+1):
					v += sin(PI*h*width)*cos(h*phase)/h
			"fold": v = sin(phase+depth*sin(phase+1.2*sin(phase*3)))
			"shimmer": v = .52*v+.29*sin(phase*2.007)+.19*sin(phase*3.985+.4*sin(t*42))
		var sample := amp*v*minf(t/attack,1)*pow(1-x,decay)*minf((span-t)/.003,1)
		left[start+j] += sample*left_gain
		right[start+j] += sample*right_gain

# Noise excited state-variable resonator, used for air, friction and crackle.
func air(at: float, span: float, f0: float, f1: float, amp: float, resonance := .7, pan := 0.0, swell := false) -> void:
	at *= time_scale
	span *= time_scale
	f0 *= pitch_scale
	f1 *= pitch_scale
	resonance *= lerpf(1.26,.82,motion)
	pan = clampf(pan*spread,-1,1)
	var start := roundi(at*RATE)
	var n := roundi(span*RATE)
	reserve(start+n)
	var low := 0.0
	var band := 0.0
	var g := 0.0
	var l := sqrt(.5-.46*pan)
	var r := sqrt(.5+.46*pan)
	for j in n:
		var x := j/float(n)
		if j%8 == 0: g = tan(PI*lerpf(f0,f1,x)/RATE)
		var bp := (band+g*(rng.randf_range(-1,1)-low))/(1+g*(resonance+g))
		var lp := low+g*bp
		band = 2*bp-band
		low = 2*lp-low
		var env := smoothstep(0,.007,j/float(RATE))*pow(1-x,1.7)
		if swell: env = x*x*minf((1-x)*18,1)
		var sample := bp*amp*env
		left[start+j] += sample*l
		right[start+j] += sample*r

func spring(at: float, span: float, hz: float, amp: float, pan := 0.0) -> void:
	at *= time_scale
	span *= time_scale
	hz *= pitch_scale
	pan = clampf(pan*spread,-1,1)
	var n := roundi(span*RATE)
	var start := roundi(at*RATE)
	reserve(start+n)
	var string := PackedFloat32Array()
	string.resize(roundi(RATE/hz))
	for i in string.size(): string[i] = rng.randf_range(-1,1)
	var l := sqrt(.5-.46*pan)
	var r := sqrt(.5+.46*pan)
	for j in n:
		var slot := j%string.size()
		var v := string[slot]
		string[slot] = (.53*v+.47*string[(slot+1)%string.size()])*(.975+.018*motion)
		var sample := v*amp*minf(j/24.0,1)*minf((n-j)/130.0,1)
		left[start+j] += sample*l
		right[start+j] += sample*r

func modes(at: float, hz: float, ratios: Array, span: float, gain: float, pan := 0.0) -> void:
	for i in ratios.size():
		tone(at,span/(1+.34*i),hz*ratios[i],hz*ratios[i]*(1.0+.002*i*motion),gain/(1+.85*i),"sine",1,2.2,pan)

func compose(id: String) -> bool:
	var e := energy
	match id:
		"air_pocket":
			tone(0,.1,235,680+320*e,.86,"sine",.54,2.2)
			air(0,.018,680,340,.36)
		"rubber_stamp":
			tone(0,.104,370,93,.9,"fold",.48,2.5)
			tone(.024,.064,125,190+90*e,.35)
		"twin_bubbles":
			tone(0,.052,190,460,.7,"sine",1.8,1.3,-.35)
			tone(.038,.085,320,750+100*e,.65,"sine",1.4,1,.35)
		"reed_snap":
			spring(0,.115,338+45*e,1.4)
			tone(.006,.055,475,245,.48,"buzz",.5,2.2)
		"nickel_edge":
			modes(0,970,[1,2.71,4.32],.12+.09*e,.65)
		"chip_stack":
			for i in 3: modes(i*.028,580+i*190,[1,1.63],.076+.028*e,.48-i*.065,(i-1)*.4)
		"ratchet_tooth":
			air(0,.026,5600,1700,.95,.39)
			tone(.009,.068,1250,860,.51,"ring",.65,3)
		"steel_washer":
			tone(0,.176+.08*e,1150,1040,.52,"fm",.35,3.2)
			modes(.014,640,[1,3.09],.125,.32)
		"coil_driver":
			tone(0,.16,330,56-9*e,.88,"buzz",.27,2)
			tone(0,.073,420,960,.5,"pwm")
		"capacitor_punch":
			air(0,.034,3900,660,1.4,.5)
			tone(.011,.165,135,53-8*e,.88,"fm",.54,2.4)
		"rectifier":
			tone(0,.108,190,94,.63,"ring",.38,1.7)
			tone(.032,.113,111,130+42*e,.64,"pwm",1.2,1.4)
		"arc_latch":
			tone(0,.06,1400,190,.63,"fold",.4,1.3)
			spring(.031,.14,123,1.4)
			tone(.049,.092,89,62,.56)
		"split_beam":
			tone(0,.12,170,65,.7,"buzz",.28,2.4)
			tone(.028,.27,290,1120+390*e,.57,"pwm",1.5,.8,-.66)
			tone(.032,.25,305,470,.51,"fm",1.4,1,.66)
		"voltage_doubler":
			tone(0,.11,205,77,.73,"fold",.48,2)
			tone(.079,.10,410,154,.62,"fold",.48,1.8)
			tone(.125,.17,325,900+300*e,.52,"shimmer",.8,1.8,.35)
		"fan_out":
			for i in 4: tone(i*.034,.20,205+i*14,430+i*(183+70*e),.39,"shimmer",1.8,1.1,(i-1.5)*.5)
		"pressure_gate":
			air(0,.13,490,3900,.95,.39,0,true)
			tone(.11,.19,180,58,.82,"buzz",.45,1.5)
			tone(.13,.18,680,1550,.38,"ring",.75,1.1,-.45)
		"echo_key":
			tone(0,.033,500,915,.66,"pwm",.6,1.4,-.35)
			tone(.043-.008*e,.044,830,1330,.51,"sine",.6,1.2,.35)
		"spring_return":
			spring(0,.13,510,1.45,-.2)
			tone(.028,.068,630,410,.48,"ring",.45,2,.27)
		"quaver":
			for i in 3: tone(i*(.025-.004*e),.020,720,980 if i%2==0 else 540,.57,"buzz",1,.9)
		"switchback":
			tone(0,.039,1420,480,.56,"fm",.58,1.6,-.45)
			tone(.035,.053,475,1570,.59,"sine",1.6,1.1,.45)
		"cut_glass":
			modes(0,870,[1,2.37,3.98,5.15],.38+.12*e,.52,-.22)
			modes(.019,1234,[1,2.17],.24,.24,.56)
		"prism":
			for i in 4: tone(i*.035,.22,520+i*210,526+i*220,.36,"shimmer",1,1.45,(i-1.5)*.53)
		"silver_filament":
			tone(0,.34,1290,1320+63*e,.45,"ring",1,1.1,.32,.038)
			spring(.006,.19,890,1.1,-.34)
		"ice_crackle":
			for i in 7:
				var onset := rng.randf_range(0,.14)
				air(onset,.018,4900,3100,.64,.45,rng.randf_range(-.8,.8))
				tone(onset,.053,950+i*170,950+i*170,.22,"fm",1,3)
		"odometer":
			for i in 4: tone(i*(.033-.008*e),.029,295+45*i,154,.55,"fold",.4,2)
		"escapement":
			for i in 3:
				air(i*.043,.017,2200,850,.94,.36,-.32)
				tone(.019+i*.043,.025,870,610,.36,"ring",1,2,.32)
		"token_chute":
			for i in 6: modes(.023*i+rng.randf_range(0,.008),430+64*i,[1,2.42],.043,.35,rng.randf_range(-.6,.6))
		"flywheel":
			tone(0,.185,100,260+120*e,.46,"pwm",1.4,.8)
			for i in 6: air(.027*i,.014,920,1700+i*90,.66,.42)
		"transformer":
			tone(0,.39,140,42,.92,"buzz",.32,1.6)
			air(.012,.17,800,170,.75,.3)
		"iron_plate":
			modes(0,115,[1,1.49,2.64,4.71,7.02],.58+.15*e,.74)
			air(0,.034,2000,440,.78)
		"counterweight":
			tone(0,.14,210,75,.78,"fold",.35,2)
			tone(.125,.28,110,46,.82,"sine",.45,1.9)
			spring(.14,.19,181,.94)
		"pressure_wave":
			air(0,.26,1300,90,1.35,.33)
			tone(.022,.39,94,41,.92,"sine",.58,1.4,0,.021)
		"coil_wind":
			tone(0,.56,115,890+310*e,.55,"pwm",1.8,.35,-.28,.065)
			tone(.13,.43,220,1480,.3,"fold",1.5,.34,.51,.11)
		"white_arc":
			air(0,.57,260,4600+1300*e,1.25,.32,-.24,true)
			tone(.22,.35,270,1590,.42,"fm",2,.25,.38,.15)
		"octave_lift":
			for i in 4: tone(0,.56,85*pow(2,i),170*pow(2,i),.32,"shimmer",1.4,.68,(i-1.5)*.31,.10+.055*i)
		"ignition_train":
			var when := 0.0
			for i in 10:
				tone(when,.042,155+44*i,360+i*88,.41,"buzz",.62,1.4,sin(i*1.2)*.56)
				when += .081-.0058*i
		"breaker_trip":
			air(0,.30,4100,200,1.4,.34)
			tone(.008,.48,174,40,.91,"buzz",.37,2.0)
			spring(.045,.25,282,.96,.48)
		"vault_burst":
			tone(0,.45,120,47,.83,"fold",.39,2.2)
			for i in 7: modes(.012+i*.029,520+i*83,[1,2.28],.14,.32,(i-3)*.26)
		"corona":
			air(0,.15,5800,1350,1.05,.41)
			for i in 5: tone(.013*i,.49,360+i*105,590+i*165,.27,"shimmer",.51,1.8,(i-2)*.43)
			tone(0,.26,90,47,.76)
		"power_down":
			tone(0,.56,1120,47,.65,"pwm",.53,1.2)
			air(.03,.27,2500,170,.78,.48)
			tone(.27,.32,120,49,.79,"sine",.63,1.7)
		"reverse_shadow":
			modes(0,226,[1,1.42,2.91],.43,.59)
			left.reverse()
			right.reverse()
			tone(.398,.12,122,66,.52,"sine",.44,2)
		"crossed_carrier":
			tone(0,.39,321,292,.48,"ring",1.1,1.1,-.52,.055)
			tone(.038,.35,445,497,.44,"fm",1.7,1.4,.52,.057)
		"missing_beat":
			tone(0,.067,240,202,.59,"fold")
			tone(.09,.042,240,217,.45,"ring",1,2,-.44)
			air(.24,.073,2100,340,.88,.38,.61)
			tone(.27,.15,121,73,.56)
		"undertow":
			spring(0,.40,87,1.35,-.47)
			left.reverse()
			right.reverse()
			tone(.032,.46,142,69,.55,"ring",1.7,1.4,.38,.095)
		_: return false
	return true

func finish(wet: float) -> AudioStreamWAV:
	var dry_frames := left.size()
	var delay := roundi(RATE*(.037+.012*motion))
	var frames := dry_frames
	if wet > 0: frames += delay*3
	reserve(frames)
	var pcm := PackedByteArray()
	pcm.resize(frames*4)
	for i in frames:
		# Short asymmetrical cross-return leaves room for the next counting beat.
		if wet > 0:
			if i >= delay: left[i] += right[i-delay]*(.24+.07*energy)*wet
			if i >= delay+141: right[i] += left[i-delay-141]*(.29+.05*energy)*wet
		var tail := clampf((frames-1-i)/100.0,0,1)
		pcm.encode_s16(4*i,roundi(30300*tanh(1.36*left[i])*tail))
		pcm.encode_s16(4*i+2,roundi(30300*tanh(1.36*right[i])*tail))
	var result := AudioStreamWAV.new()
	result.mix_rate = RATE
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.stereo = true
	result.data = pcm
	return result
