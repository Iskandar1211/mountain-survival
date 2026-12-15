shader_type sky;
uniform vec3 sun;
uniform float day;
uniform float cloud;
uniform float dusk;
uniform float obscurity;
uniform vec3 fog_tint;
uniform sampler2D weather_map : repeat_enable, filter_linear_mipmap;
float stars(vec3 v,float scale){
	vec3 u=v*scale;
	vec3 id=floor(u);
	vec3 x=fract(id*vec3(.1031,.103,.0973));
	x+=dot(x,x.yzx+33.33);
	float lum=fract((x.x+x.y)*x.z);
	float size=length(fract(u)-.5);
	return smoothstep(.994,1.,lum)*(1.-smoothstep(.04,.38,size));
}
void sky(){
	vec3 d=normalize(EYEDIR);
	float y=max(d.y,0.);
	float toward=clamp(dot(d,sun),0.,1.);
	float scatter=pow(toward,4.);
	float s=distance(d,sun);
	float m=distance(d,-sun);
	vec3 dark=vec3(.0025,.0055,.028);
	vec3 zenith=mix(dark,vec3(.014,.158,.41),day);
	vec3 middle=mix(vec3(.009,.027,.072),vec3(.081,.37,.675),day);
	vec3 rim=mix(vec3(.036,.064,.135),vec3(.92,.962,1.),day);
	rim=mix(rim,vec3(1.75,.43,.099),dusk*(.54+.46*scatter));
	middle=mix(middle,vec3(.31,.107,.19)+vec3(.76,.179,.02)*scatter,dusk*.89);
	vec3 col=mix(rim,middle,smoothstep(.0,.47,y));
	col=mix(col,zenith,smoothstep(.27,.98,y));
	col+=vec3(1.,.67,.35)*scatter*(.34+.72*dusk)*smoothstep(-.13,.08,sun.y);
	if (!AT_CUBEMAP_PASS){
		float night=(1.-day)*(1.-dusk)*smoothstep(.09,.32,y);
		vec2 p=d.xz/(y+.15);
		vec4 star_dust=texture(weather_map,p*.18);
		float belt=1.-smoothstep(.02,.38,abs(d.x+.36*d.z+.16));
		col+=night*(stars(d,145.)*3.+stars(d,301.)*1.12+
			vec3(.059,.077,.12)*belt*pow(star_dust.r,2.)*(.27+star_dust.g));
		vec3 halo=vec3(1.,.77,.52)*(.011/(s+.014)+.15*exp(-s*6.));
		col+=halo*smoothstep(-.13,.06,sun.y);
		col+=vec3(1.,.82,.54)*(9.*(1.-smoothstep(.021,.024,s))+.53*exp(-s*23.));
		col+=vec3(.55,.76,1.)*(1.-day)*(.006/(m+.019)+1.9*(1.-smoothstep(.026,.028,m)));
		// Two cloud decks drift at separate speeds. Their density controls both
		// the lit fringe and the dark base. The reflected camera shares TIME.
		vec2 uv=p*vec2(.159,.225)+vec2(TIME*.00147,0.);
		vec4 layer=texture(weather_map,uv);
		vec4 grains=texture(weather_map,uv*2.36+layer.rg*.024+vec2(.0,TIME*.0013));
		float billow=layer.r*.68+grains.a*.205+grains.r*.115;
		float edge=.535-cloud*.167;
		float thick=smoothstep(edge-.021,edge+.095,billow);
		float veil=smoothstep(.48,.71,texture(weather_map,uv*vec2(.92,1.71)+.16).r);
		float halo_edge=1.-smoothstep(.0,.14,abs(billow-edge));
		vec3 base=mix(vec3(.021,.034,.083),vec3(.527,.679,.91),day);
		vec3 light=mix(vec3(.071,.111,.169),vec3(1.37,1.41,1.47),day);
		light=mix(light,vec3(1.87,.585,.19),dusk);
		base=mix(base,vec3(.31,.121,.198),dusk);
		float volume=clamp(.52+1.7*(layer.a-.46)+.6*halo_edge+grains.g*.19-.36*cloud,0.,1.);
		vec3 cumulus=mix(base,light,volume);
		cumulus+=vec3(1.,.7,.48)*halo_edge*pow(toward,19.)*1.35;
		col=mix(col,light,veil*.06);
		col=mix(col,cumulus,thick*smoothstep(.045,.19,y)*.94);
	}
	col=mix(col,vec3(.23,.295,.38)*(.094+day),cloud*.83);
	COLOR=mix(col,fog_tint,obscurity*(1.-.52*y));
}
