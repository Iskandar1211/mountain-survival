shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
global uniform vec4 pamir_weather;
uniform bool first_person=false;
instance uniform float highlight=0.;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D timber : filter_linear_mipmap, repeat_enable;
varying vec3 local_p;
varying float altitude;
varying vec3 world_n;
void vertex(){
	local_p = VERTEX;
	altitude = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
	world_n = MODEL_NORMAL_MATRIX*NORMAL;
	COLOR.rgb = pow(COLOR.rgb,vec3(2.2));
	if(UV.y>0.0){
		vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float wave=sin(dot(p.xz,vec2(.43,.29))+TIME*1.51)+.33*sin(p.y*4.7+p.z*1.7+TIME*3.95);
		VERTEX+=UV.y*pamir_weather.y*vec3(.075*wave,.041*sin(1.45*wave),-.032*wave);
	}
}
void fragment(){
	int kind = int(UV.x+.5);
	vec3 tint = COLOR.rgb;
	float gloss=0.0;
	if(kind==1 || kind==2 || kind==11){
		vec4 wood=texture(timber,UV2*(kind==1 ? vec2(.61,.83) : vec2(.44,.92)));
		float grain=kind==1? wood.g:wood.r;
		tint*=.32+1.4*grain;
		tint*=1.0-.22*smoothstep(.57,.84,wood.b);
		NORMAL = normalize(NORMAL+vec3(dFdx(wood.a),dFdy(wood.a),0.)*.7);
	} else if(kind==3){
		float grain=length(UV2)+texture(timber,UV2*.31).r*.11;
		tint*=.79+.15*sin(grain*49.)+.12*cos(grain*68.);
		tint*=1.-smoothstep(.88,.97,length(UV2))*.56;
	} else if(kind==4 || kind==10){
		vec2 p=local_p.xz+vec2(.61,.79)*local_p.y;
		vec4 rock = texture(mineral,p*.49);
		vec4 grit = texture(mineral,p*1.91);
		float fleck = smoothstep(.45,.68,rock.a*.67+grit.r*.33);
		float crack = smoothstep(.03,.12,rock.b+grit.r*.031);
		tint*=(.51+.58*rock.r+.49*grit.g)*(.63+.37*crack);
		if(kind==4 && !first_person){
			tint=mix(tint,vec3(.164,.181,.063),fleck*max(0.,world_n.y)*.48*(1.-smoothstep(15.,55.,altitude)));
		}
		NORMAL=normalize(NORMAL+vec3(dFdx(grit.b),dFdy(grit.b),0.)*.29);
	} else if (kind==5 || kind==6) {
		if (!FRONT_FACING && world_n.y>0.) NORMAL=-NORMAL;
		tint*=.87+.18*UV2.y;
	} else if (kind==7 || kind==9) {
		vec4 fiber=texture(timber,vec2(local_p.z+local_p.x,local_p.y)*vec2(1.37,3.4));
		tint*=.76+.49*fiber.r;
	} else if (kind==8) {
		gloss=.6;
	}
	float wet=pamir_weather.x*.53;
	float snowy=smoothstep(.32,.83,world_n.y)*max(pamir_weather.z,smoothstep(63.,81.,altitude));
	ALBEDO=mix(tint*(1.-wet*.34),vec3(.76,.82,.91),snowy*.85);
	if(first_person){
		ALBEDO=tint;
		EMISSION=tint*vec3(.14,.20,.28)*(.75+pamir_weather.w*.36);
	} else if(kind==9) {
		EMISSION=tint*vec3(.124,.112,.106)*pamir_weather.w;
	}
	if(highlight>.5 && kind!=5 && kind!=6) {
		float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		EMISSION+=vec3(1.,.54,.13)*(.057+edge*.43);
	}
	ROUGHNESS=clamp(.93-wet-gloss,.24,1.);
	METALLIC=gloss;
	SPECULAR=.21+gloss*.36;
}
