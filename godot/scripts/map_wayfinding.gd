extends RefCounted

# Centre lines of the major streets and the two bridges in harbour_street_plan.png.
# All coordinates are native chart pixels. Intersections share the same point.
const STREETS := [
	# Lower harbour road and the west bridge.
	[Vector2(0,328),Vector2(41,341),Vector2(85,359),Vector2(114,374),Vector2(133,380),Vector2(163,376),Vector2(196,366),Vector2(230,382),Vector2(257,400),Vector2(278,418),Vector2(292,435),Vector2(313,456),Vector2(358,478),Vector2(411,502),Vector2(451,518)],
	# North bank and its inland approach.
	[Vector2(139,142),Vector2(131,170),Vector2(130,210),Vector2(133,245),Vector2(145,274),Vector2(145,298),Vector2(157,328),Vector2(172,350),Vector2(196,366)],
	[Vector2(145,274),Vector2(169,252),Vector2(191,243),Vector2(225,242),Vector2(254,235),Vector2(286,236),Vector2(316,245),Vector2(347,257),Vector2(365,270)],
	[Vector2(230,382),Vector2(241,350),Vector2(263,330),Vector2(291,319),Vector2(323,310),Vector2(353,306),Vector2(386,306),Vector2(416,300),Vector2(451,272),Vector2(487,244),Vector2(527,231),Vector2(553,225),Vector2(575,202),Vector2(602,188),Vector2(631,183),Vector2(666,187),Vector2(693,199),Vector2(722,201)],
	[Vector2(353,306),Vector2(358,288),Vector2(365,270),Vector2(400,236),Vector2(426,209),Vector2(455,179),Vector2(481,153),Vector2(507,137),Vector2(548,128),Vector2(591,124),Vector2(612,122)],
	[Vector2(191,243),Vector2(207,218),Vector2(217,190),Vector2(238,166),Vector2(273,145),Vector2(305,129),Vector2(337,112),Vector2(362,100)],
	[Vector2(0,141),Vector2(42,137),Vector2(80,135),Vector2(117,130),Vector2(129,132),Vector2(139,142),Vector2(164,154),Vector2(194,169),Vector2(212,179),Vector2(217,190)],
	[Vector2(139,142),Vector2(161,111),Vector2(180,78),Vector2(194,47),Vector2(215,0)],
	[Vector2(362,100),Vector2(391,126),Vector2(420,149),Vector2(455,179),Vector2(472,204),Vector2(487,244)],
	[Vector2(362,100),Vector2(361,67),Vector2(367,47),Vector2(380,17),Vector2(390,0)],
	[Vector2(361,67),Vector2(399,55),Vector2(444,45),Vector2(473,45),Vector2(501,50),Vector2(547,59),Vector2(583,73),Vector2(606,84)],
	[Vector2(649,0),Vector2(628,29),Vector2(612,60),Vector2(606,84),Vector2(608,104),Vector2(612,122),Vector2(620,153),Vector2(631,183)],
	# East bridge and the outer road towards the lighthouse.
	[Vector2(612,122),Vector2(638,128),Vector2(666,138),Vector2(693,151),Vector2(704,170),Vector2(722,201),Vector2(738,229),Vector2(751,256),Vector2(768,290),Vector2(786,331),Vector2(805,364)],
	[Vector2(693,151),Vector2(708,122),Vector2(740,95),Vector2(774,79),Vector2(811,68),Vector2(852,55),Vector2(887,47),Vector2(920,47),Vector2(960,55)],
	[Vector2(751,256),Vector2(786,246),Vector2(827,234),Vector2(861,204),Vector2(899,177),Vector2(929,164),Vector2(960,156)],
	# South bank and quay approaches.
	[Vector2(292,435),Vector2(314,407),Vector2(339,384),Vector2(366,370),Vector2(403,360),Vector2(443,361),Vector2(480,366),Vector2(514,366),Vector2(544,356),Vector2(566,335),Vector2(584,300),Vector2(609,275),Vector2(643,261),Vector2(671,262),Vector2(712,267),Vector2(751,256)],
	[Vector2(313,456),Vector2(307,477),Vector2(300,510),Vector2(292,547),Vector2(280,575),Vector2(266,599)],
	[Vector2(451,518),Vector2(443,540),Vector2(435,566),Vector2(425,599)],
	[Vector2(451,518),Vector2(474,511),Vector2(508,502),Vector2(539,501),Vector2(574,500),Vector2(587,474),Vector2(612,452),Vector2(644,441),Vector2(677,444),Vector2(721,458),Vector2(763,467),Vector2(805,486),Vector2(846,511),Vector2(887,538)],
	[Vector2(539,501),Vector2(535,482),Vector2(546,457),Vector2(558,431),Vector2(550,404),Vector2(537,381),Vector2(514,366)],
	[Vector2(558,431),Vector2(603,416),Vector2(644,400),Vector2(674,390),Vector2(716,387),Vector2(766,384),Vector2(805,364),Vector2(839,349),Vector2(873,332),Vector2(920,306),Vector2(960,290)],
	[Vector2(805,364),Vector2(813,387),Vector2(837,406),Vector2(865,418),Vector2(906,427),Vector2(960,434)],
	[Vector2(674,390),Vector2(680,351),Vector2(698,321),Vector2(724,305),Vector2(768,290)],
]

var network := AStar2D.new()
var edges: Array[Vector2i] = []

func _init() -> void:
	var junctions := {}
	for street: Array in STREETS:
		var previous := -1
		for point: Vector2 in street:
			if not junctions.has(point):
				junctions[point] = junctions.size()
				network.add_point(junctions[point],point)
			var current: int = junctions[point]
			if previous >= 0:
				edges.append(Vector2i(previous,current))
				network.connect_points(previous,current)
			previous = current

func street_entrance(address: Vector2) -> Dictionary:
	var entrance := {}
	var nearest := INF
	for edge: Vector2i in edges:
		var kerb := Geometry2D.get_closest_point_to_segment(address,network.get_point_position(edge.x),network.get_point_position(edge.y))
		var distance := address.distance_squared_to(kerb)
		if distance < nearest:
			nearest = distance
			entrance = {"kerb":kerb,"edge":edge}
	return entrance

func connect_entrance(id: int, entrance: Dictionary) -> void:
	network.add_point(id,entrance.kerb)
	network.connect_points(id,entrance.edge.x)
	network.connect_points(id,entrance.edge.y)

func route(origin: Vector2, destination: Vector2) -> PackedVector2Array:
	var first := street_entrance(origin)
	var last := street_entrance(destination)
	var start := network.get_available_point_id()
	connect_entrance(start,first)
	var finish := network.get_available_point_id()
	connect_entrance(finish,last)
	if first.edge == last.edge: network.connect_points(start,finish)
	var streets := network.get_point_path(start,finish)
	network.remove_point(start)
	network.remove_point(finish)
	if streets.is_empty(): return streets
	# The short stems from a landmark to the kerb keep the line attached
	# even where a large illustration sits away from its doorway.
	streets.insert(0,origin)
	streets.append(destination)
	return streets
