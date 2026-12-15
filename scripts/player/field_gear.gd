extends RefCounted
## Geometry around the right-hand grip, in metres. The sleeve exits the frame
## toward the player. The gauntlet rotates independently of the sleeve.
const G = preload("res://scripts/world/geometry.gd")
const OAK := Color("95613b")
const BINDING := Color("c09b67")
const LEATHER := Color("815030")
const SOLE := Color("362e28")
const CANVAS := Color("b74c22")
const TRIM := Color("23353a")
const FLINT := Color("56616a")
const HELD := ["axe","pick","hammer","torch","berry","water","mushroom","stick"]

static func geometry(id: String,with_hand:=true) -> ArrayMesh:
	var key := ("gear_" if with_hand else "object_")+id
	if G.cache.has(key): return G.cache[key]
	var g := G.new()
	if with_hand: glove(g)
	match id:
		"water": flask(g)
		"mushroom","berry": snack(g,id)
		_:
			var h := .315 if id!="torch" else .266
			g.tube(Vector3(0,-.173,.017),Vector3.ZERO,.021,.017,OAK,G.WOOD,11,true)
			g.tube(Vector3.ZERO,Vector3.UP*h,.017,.023,OAK,G.WOOD,11,true)
			g.tube(Vector3.UP*.069,Vector3.UP*.128,.019,.02,LEATHER,G.CLOTH,12)
			for i in 5:
				var base := Vector3.UP*(.072+.012*i)
				g.tube(base,base+Vector3.UP*.002,.0205,.0205,SOLE,G.FUR,12)
			if id=="stick": g.tube(Vector3.UP*.187,Vector3(-.1,.269,0),.01,.004,OAK,G.BARK,6,true)
			if id=="torch":
				g.tube(Vector3.UP*.172,Vector3.UP*.292,.029,.049,SOLE,G.BARK,11,true,Color("69251a"))
				for i in 7:
					var p := Vector3.UP*(.174+.011*i)
					g.tube(p,p+Vector3.UP*.01,.031+i*.002,.033+i*.002,BINDING.darkened(i*.07),G.CLOTH,11)
			if id in ["axe","pick","hammer"]:
				tool_head(g,id)
				lashing(g,id)
	return g.finish(key)

static func sleeve() -> ArrayMesh:
	if G.cache.has("parka"): return G.cache.parka
	var g := G.new()
	var wrist := Vector3.ZERO
	var elbow := Vector3.BACK*.57
	var dir := Vector3.BACK
	var up := Vector3.UP
	g.tube(wrist,elbow,.046,.094,CANVAS,G.CLOTH,12)
	for i in 4:
		var base := wrist+dir*(.016+i*.034)
		var r := .057+i*.0049
		g.tube(base,base+dir*.026,r,r+.002,CANVAS.lightened(i*.015),G.CLOTH,12)
	g.tube(wrist-dir*.014,wrist+dir*.04,.052,.064,TRIM,G.CLOTH,14,true)
	g.tube(wrist+dir*.033,wrist+dir*.043,.064,.063,Color("162324"),G.CLOTH,14)
	g.tube(wrist+dir*.012,wrist+dir*.022,.061,.062,Color("cb874e"),G.CLOTH,14)
	# A panel seam on the outside of the insulated sleeve.
	g.tube(wrist+dir*.046+up*.066,elbow+up*.089,.0031,.003,Color("ec9650"),G.CLOTH,5)
	return g.finish("parka")

static func glove(g: G) -> void:
	g.ellipsoid(Vector3(.047,-.006,.016),Vector3(.046,.065,.052),SOLE,G.CLOTH,10,6)
	g.ellipsoid(Vector3(.047,.003,.036),Vector3(.04,.055,.038),LEATHER,G.CLOTH,10,6)
	# Curved fingers overlap the handle and end at the palm.
	for i in 4:
		var y := .041-i*.026
		var r := .0167-i*.00071
		var a := Vector3(.046,y-.003,-.018)
		var b := Vector3(.012,y,-.034)
		var c := Vector3(-.024,y,-.021)
		var d := Vector3(-.021,y,.014)
		var tint := LEATHER.lightened((3-i)*.024)
		g.tube(a,b,r*1.2,r,tint,G.CLOTH,8,true)
		g.tube(b,c,r,r,tint,G.CLOTH,8,true)
		g.tube(c,d,r,r*.92,SOLE.lightened(.074),G.CLOTH,8,true)
		g.ellipsoid(c,Vector3.ONE*r,tint,G.CLOTH,7,4)
		g.ellipsoid(d,Vector3.ONE*r*.98,LEATHER,G.CLOTH,7,4)
	# Thumb crosses over the index and middle knuckles.
	var p := Vector3(.054,.012,.049)
	var q := Vector3(.009,.05,.039)
	var t := Vector3(-.026,.036,.027)
	g.tube(p,q,.025,.019,LEATHER,G.CLOTH,9,true)
	g.tube(q,t,.02,.017,Color("9a653a"),G.CLOTH,9,true)
	g.ellipsoid(t,Vector3(.019,.017,.019),Color("976039"),G.CLOTH)
	g.tube(p+Vector3(0,.014,.018),q+Vector3(0,.012,.015),.0015,.0013,Color("d5ac70"),G.CLOTH,5)

static func tool_head(g: G,id: String) -> void:
	if id=="hammer":
		g.tube(Vector3(-.099,.266,0),Vector3(.081,.266,0),.064,.065,Color("65422c"),G.WOOD,10,true)
		for x: float in [-.087,.055]:
			g.tube(Vector3(x,.266,0),Vector3(x+.019,.266,0),.066,.066,Color("4b4d4c"),G.METAL,10)
		return
	# Sectional silhouettes make the stone edge readable in profile and in motion.
	var slices: Array[Vector4]
	if id=="pick":
		slices=[Vector4(-.216,.206,.003,.002),Vector4(-.164,.244,.015,.014),
			Vector4(-.081,.272,.022,.023),Vector4(.013,.276,.038,.034),Vector4(.11,.262,.021,.022),Vector4(.172,.227,.008,.008)]
	else:
		slices=[Vector4(-.158,.232,.081,.003),Vector4(-.139,.246,.078,.016),
			Vector4(-.096,.257,.058,.033),Vector4(-.035,.268,.044,.038),
			Vector4(.036,.27,.04,.034),Vector4(.068,.269,.028,.022)]
	var last := PackedVector3Array()
	for j in slices.size():
		var s := slices[j]
		var points := PackedVector3Array()
		var radii := Vector3(.0,s.z,s.w)
		for i in 9:
			var a := (i+.21)*TAU/9.
			var section := Vector3(0,cos(a),sin(a))*radii
			section.x = .0025*sin(3.7*i+j)
			if j==0 and id=="axe": section.x-=section.y*.19
			points.append(Vector3(s.x,s.y,0)+section)
		if j==0 or j==slices.size()-1:
			var axis := Vector3.LEFT if j==0 else Vector3.RIGHT
			for i in 9: g.tri(points[i],points[(i+1)%9],Vector3(s.x,s.y,0),FLINT,G.STONE,axis)
		if j>0:
			for i in 9:
				var k := (i+1)%9
				var n := Vector3(0,cos((i+.7)*TAU/9.),sin((i+.7)*TAU/9.))
				var shade := Color("b2bac0") if j==1 else FLINT.lightened(.15*absf(sin(i*3.69+j)))
				g.tri(last[i],last[k],points[i],shade,G.STONE,n)
				g.tri(last[k],points[k],points[i],shade.darkened(.137),G.STONE,n)
		last=points

static func lashing(g: G,id: String) -> void:
	for i in 6:
		var p := Vector3.UP*(.178+.0081*i)
		g.tube(p,p+Vector3.UP*.0077,.024,.024,BINDING.darkened(.24*(i%2)),G.CLOTH,11)
	var offset := .079 if id=="hammer" else .043
	for s: int in [-1,1]:
		for i in 3:
			var left := Vector3(-.025+i*.008,.215,offset*s*.82)
			var right := Vector3(.009+i*.008,.306,offset*s*.91)
			g.tube(left,right,.005,.005,BINDING.darkened(.134*i),G.CLOTH,6)
			g.tube(right,Vector3(right.x,.318,.0),.005,.005,BINDING.darkened(.134*i),G.CLOTH,6)
			g.tube(left,Vector3(left.x,.203,.0),.005,.005,BINDING.darkened(.134*i),G.CLOTH,6)
			g.tube(Vector3(-left.x,left.y,left.z),Vector3(-right.x,right.y,right.z),.005,.005,LEATHER.lightened(.16),G.CLOTH,6)

static func flask(g: G) -> void:
	var steel := Color("a3b7bb")
	g.tube(Vector3.UP*-.069,Vector3.UP*.113,.042,.044,TRIM,G.METAL,14,true)
	g.tube(Vector3.UP*.105,Vector3.UP*.137,.045,.028,steel,G.METAL,14)
	g.tube(Vector3.UP*.129,Vector3.UP*.167,.028,.028,TRIM,G.METAL,14,true)
	g.tube(Vector3.UP*.149,Vector3.UP*.157,.029,.029,CANVAS,G.CLOTH,14)
	g.tube(Vector3.UP*.077,Vector3.UP*.087,.045,.045,Color("ddb181"),G.CLOTH,14)

static func snack(g: G,id: String) -> void:
	if id=="mushroom":
		g.tube(Vector3.UP*-.049,Vector3.UP*.115,.021,.016,Color("ffdfaa"),G.PLAIN,9)
		g.ellipsoid(Vector3.UP*.115,Vector3(.077,.053,.077),Color("e2822c"),G.PLAIN,12)
		g.ellipsoid(Vector3.UP*.104,Vector3(.079,.025,.079),Color("f2ca8e"))
	else:
		g.tube(Vector3.UP*-.05,Vector3.UP*.138,.01,.006,Color("70602a"),G.WOOD,7)
		for i in 15:
			var pos := Vector3(cos(i*2.4)*.028,.081+.004*i,sin(i*2.4)*.029)
			g.ellipsoid(pos,Vector3.ONE*.018,Color("d42631").lightened(.035*(i%3)))
		for i in 5:
			var d := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
			var side := d.cross(Vector3.UP)*.025
			g.blade(Vector3.UP*.131-side,Vector3.UP*.131+side,Vector3.UP*.157+d*.073,Color("526e27"),Color("87a44e"),0.)
