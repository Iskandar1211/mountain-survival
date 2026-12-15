extends RefCounted
## Shapes in metres, looking down -Z. Cross-sections run from shoulders to tail.
const G = preload("res://scripts/world/geometry.gd")
enum { HARE, STAG, WOLF, BEAR }
const COATS := [Color("ac9173"),Color("99522a"),Color("686462"),Color("533525")]
const HEAD := [Vector3(0,.265,-.174),Vector3(0,1.765,-.907),Vector3(0,.93,-.631),Vector3(0,1.082,-.93)]
const TAIL := [Vector3(0,.168,.182),Vector3(0,1.21,.68),Vector3(0,.653,.518),Vector3(0,.81,.72)]
const CREAM := Color("efdfbf")
const BLACK := Color("211b17")
const FUR := G.FUR

static func shape(kind: int,part: String) -> ArrayMesh:
	var key := "fauna_%d_%s"%[kind,part]
	if G.cache.has(key): return G.cache[key]
	var g := G.new()
	var coat: Color=COATS[kind]
	match part:
		"body": torso(g,kind,coat)
		"head": head(g,kind,coat)
		"tail": tail(g,kind,coat)
		_: limb(g,kind,coat,part)
	return g.finish(key)

static func loft(g: G,sections: Array[Vector4],coat: Color,under: Color,back: Color) -> void:
	var old := PackedVector3Array()
	for j in sections.size():
		var s := sections[j]
		var ring := PackedVector3Array()
		for i in 12:
			var a := i*TAU/12
			ring.append(Vector3(cos(a)*s.z,s.y+sin(a)*s.w,s.x))
		if j!=0:
			for i in 12:
				var k := (i+1)%12
				var angle := (i+.5)*TAU/12
				var n := Vector3(cos(angle),sin(angle),0)
				var shade := coat.lerp(under,smoothstep(.27,.91,-n.y))
				shade=shade.lerp(back,smoothstep(.39,.97,n.y))
				g.quad(old[i],old[k],ring[k],ring[i],shade,FUR,n)
		if j==0 or j==sections.size()-1:
			var axis := Vector3.FORWARD if j==0 else Vector3.BACK
			for i in 12:
				g.tri(ring[i],ring[(i+1)%12],Vector3(0,s.y,s.x),coat,FUR,axis)
		old=ring

static func torso(g: G,k: int,c: Color) -> void:
	match k:
		HARE:
			loft(g,[Vector4(-.179,.196,.042,.057),Vector4(-.089,.159,.084,.102),
					Vector4(.055,.15,.101,.127),Vector4(.139,.153,.092,.118),Vector4(.204,.154,.052,.068)],
					c,CREAM,Color("6d543e"))
			g.ellipsoid(Vector3(0,.195,-.125),Vector3(.071,.104,.089),c,FUR)
		STAG:
			loft(g,[Vector4(-.69,1.196,.114,.211),Vector4(-.5,1.115,.233,.331),
					Vector4(-.21,1.087,.259,.321),Vector4(.112,1.085,.231,.269),
					Vector4(.38,1.124,.205,.235),Vector4(.543,1.171,.207,.271),Vector4(.714,1.19,.128,.171)],
					c,Color("d3a870"),Color("613320"))
			loft(g,[Vector4(-1.0,1.72,.077,.102),Vector4(-.86,1.61,.128,.228),
					Vector4(-.73,1.43,.158,.293),Vector4(-.55,1.29,.217,.33),Vector4(-.316,1.186,.19,.212)],
					Color("7d4324"),Color("b58056"),Color("51281b"))
			g.ellipsoid(Vector3(0,1.157,.676),Vector3(.146,.171,.069),Color("e6bd80"),FUR)
			for side: int in [-1,1]:
				g.ellipsoid(Vector3(side*.139,1.069,.49),Vector3(.123,.307,.198),c,FUR)
				g.ellipsoid(Vector3(side*.147,1.04,-.455),Vector3(.104,.29,.16),c.darkened(.085),FUR)
		WOLF:
			loft(g,[Vector4(-.635,.82,.092,.169),Vector4(-.472,.729,.167,.251),Vector4(-.31,.686,.191,.257),
				Vector4(.046,.641,.159,.179),Vector4(.307,.642,.121,.13),Vector4(.44,.667,.145,.181),Vector4(.553,.668,.093,.132)],
				c,Color("dbccb7"),Color("333334"))
			g.ellipsoid(Vector3(0,.779,-.494),Vector3(.197,.267,.222),Color("777371"),FUR)
			for s: int in [-1,1]:
				g.ellipsoid(Vector3(s*.081,.63,.37),Vector3(.09,.198,.14),c,FUR)
				for j in 4:
					var p := Vector3(s*.123,.737+j*.038,-.527)
					g.tube(p,p+Vector3(s*.093,-.092,.115),.086,.003,Color("a9a195"),FUR,5)
		BEAR:
			loft(g,[Vector4(-.924,1.052,.182,.224),Vector4(-.705,.95,.319,.421),
				Vector4(-.47,.965,.427,.507),Vector4(-.245,.90,.403,.469),Vector4(.121,.851,.423,.466),
				Vector4(.49,.846,.368,.441),Vector4(.748,.836,.281,.318),Vector4(.83,.883,.112,.196)],
				c,Color("301e18"),Color("794d33"))
			for s: int in [-1,1]:
				g.ellipsoid(Vector3(s*.213,.82,-.498),Vector3(.221,.47,.26),c.darkened(.08),FUR)
				g.ellipsoid(Vector3(s*.196,.759,.482),Vector3(.194,.431,.291),c,FUR)

static func head(g: G,k: int,c: Color) -> void:
	var eye := Vector3.ZERO
	var size := 0.019
	match k:
		HARE:
			g.ellipsoid(Vector3.ZERO,Vector3(.086,.086,.113),c,FUR,10)
			g.ellipsoid(Vector3(0,-.025,-.079),Vector3(.057,.048,.066),CREAM,FUR)
			g.ellipsoid(Vector3(0,-.017,-.141),Vector3(.017,.012,.011),BLACK)
			eye=Vector3(.063,.014,-.063)
			size=.014
			for s: int in [-1,1]:
				var turn := Basis(Vector3.RIGHT,.26)*Basis(Vector3.FORWARD,s*.225)
				var p := Vector3(.06*s,.151,.042)
				g.ellipsoid(p,Vector3(.035,.132,.024),c,FUR,7,6,turn)
				g.ellipsoid(p+Vector3(0,.008,-.015),Vector3(.022,.107,.015),Color("bc7d65"),FUR,7,5,turn)
		STAG:
			loft(g,[Vector4(-.333,-.124,.067,.072),Vector4(-.248,-.084,.083,.107),
				Vector4(-.081,.002,.143,.168),Vector4(.058,.018,.132,.143),Vector4(.134,.031,.064,.069)],
				c,Color("ddba8e"),Color("754525"))
			g.ellipsoid(Vector3(0,-.113,-.336),Vector3(.074,.053,.049),BLACK)
			eye=Vector3(.119,.028,-.137)
			for s: int in [-1,1]:
				var rot := Basis(Vector3.FORWARD,s*1.11)
				g.ellipsoid(Vector3(.191*s,.127,.048),Vector3(.058,.144,.036),c,FUR,7,4,rot)
				g.ellipsoid(Vector3(.191*s,.127,.024),Vector3(.041,.125,.018),Color("dfb380"),FUR,7,4,rot)
				antler(g,s)
		WOLF:
			loft(g,[Vector4(-.277,-.075,.056,.042),Vector4(-.21,-.068,.08,.066),
					Vector4(-.086,.006,.14,.117),Vector4(.029,.012,.159,.15),Vector4(.137,.019,.122,.118)],
					c,CREAM,Color("49474b"))
			g.ellipsoid(Vector3(0,-.062,-.274),Vector3(.057,.038,.046),BLACK)
			eye=Vector3(.091,.021,-.146)
			size=.017
			for s: int in [-1,1]:
				var ear := Vector3(s*.087,.101,.028)
				var end := ear+Vector3(s*.038,.165,.013)
				g.tube(ear,end,.069,.009,Color("3d3b3c"),FUR,6)
				g.tri(ear+Vector3(-.04,.01,-.055),end+Vector3(0,-.024,-.019),ear+Vector3(.04,.01,-.055),Color("ae9082"),FUR,Vector3.FORWARD)
				g.ellipsoid(Vector3(s*.094,-.046,-.104),Vector3(.051,.047,.078),Color("cabba6"),FUR)
		BEAR:
			g.ellipsoid(Vector3.ZERO,Vector3(.263,.258,.297),c,FUR,10,7)
			g.ellipsoid(Vector3(0,-.067,-.248),Vector3(.147,.129,.227),Color("bc8657"),FUR)
			g.ellipsoid(Vector3(0,-.036,-.446),Vector3(.107,.079,.076),BLACK)
			eye=Vector3(.149,.046,-.234)
			size=.025
			for s: int in [-1,1]:
				g.ellipsoid(Vector3(.184*s,.192,.006),Vector3(.092,.092,.046),c,FUR)
				g.ellipsoid(Vector3(.184*s,.192,-.024),Vector3(.063,.071,.03),Color("311e17"),FUR)
	for s: int in [-1,1]:
		var p := Vector3(eye.x*s,eye.y,eye.z)
		g.ellipsoid(p,Vector3.ONE*size,BLACK,G.PLAIN,7,4)
		g.ellipsoid(p+Vector3(.37*s,.41,-.73)*size,Vector3.ONE*size*.29,Color.WHITE,G.PLAIN,5,3)

static func antler(g: G,s: int) -> void:
	var bone := Color("ab805a")
	var root := Vector3(s*.07,.109,.0)
	var beam := [root,Vector3(s*.135,.31,.027),Vector3(s*.282,.474,.061),Vector3(s*.32,.64,.23),Vector3(s*.402,.785,.29)]
	for i in range(4):
		g.tube(beam[i],beam[i+1],.036-.007*i,.029-.007*i,bone.lightened(i*.055),FUR,6)
	for i in range(1,4):
		var p: Vector3=beam[i]
		g.tube(p,p+Vector3(.039*s,.131+i*.031,-.145),.022,.003,Color("d9b47e"),FUR,6)
	g.tube(beam[2],beam[2]+Vector3(.164*s,.194,.0),.021,.003,Color("dfbd8d"),FUR,5)

static func tail(g: G,k: int,c: Color) -> void:
	match k:
		HARE: g.ellipsoid(Vector3(0,.012,.02),Vector3(.048,.044,.062),CREAM,FUR)
		STAG: g.tube(Vector3.ZERO,Vector3(0,-.13,.16),.065,.017,c.darkened(.24),FUR)
		WOLF:
			g.tube(Vector3.ZERO,Vector3(0,-.21,.231),.064,.113,c,FUR)
			g.tube(Vector3(0,-.21,.231),Vector3(0,-.319,.482),.113,.062,c.darkened(.19),FUR)
			g.tube(Vector3(0,-.319,.482),Vector3(0,-.341,.608),.062,.002,Color("2d2b2d"),FUR)
		BEAR: g.ellipsoid(Vector3(0,0,.064),Vector3(.081,.084,.082),c,FUR)

static func limb(g: G,k: int,c: Color,part: String) -> void:
	if part=="foot":
		var size: Vector3=[Vector3(.029,.022,.069),Vector3(.041,.05,.074),Vector3(.055,.044,.082),Vector3(.104,.083,.167)][k]
		g.ellipsoid(Vector3(0,0,-size.z*.44),size,BLACK if k==STAG else c.darkened(.2),FUR)
		return
	var width: float=[.033,.093,.074,.176][k]
	var begin := width
	var end := width*.57
	if part=="shin":
		begin=end
		end=width*.48
	elif part=="ankle":
		begin=width*.48
		end=width*.39
	if k==BEAR:
		begin*=1.23
		end*=1.27
	g.tube(Vector3.ZERO,Vector3.DOWN,begin,end,c if part=="thigh" else c.darkened(.16),FUR,7,true)
