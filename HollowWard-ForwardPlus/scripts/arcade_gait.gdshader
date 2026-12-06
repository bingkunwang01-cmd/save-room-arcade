shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 tile;
uniform int species;
uniform float phase;
uniform vec4 tint : source_color = vec4(1.);
void vertex(){
	mat4 model = MODEL_MATRIX;
	model[0].xyz = normalize(INV_VIEW_MATRIX[0].xyz)*length(MODEL_MATRIX[0].xyz);
	model[1].xyz = normalize(INV_VIEW_MATRIX[1].xyz)*length(MODEL_MATRIX[1].xyz);
	model[2].xyz = normalize(INV_VIEW_MATRIX[2].xyz)*length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * model;
}
void fragment(){
	vec2 grid = vec2(3.,2.);
	vec2 uv = UV*grid-tile;
	vec2 p = uv;
	float swing = sin(phase);
	if(species==0){
		// Opposing feet and knife arm, with the head anchored over the neck.
		float side = smoothstep(.43,.57,uv.x)*2.-1.;
		p.y += side*swing*(.051*smoothstep(.53,.91,uv.y)+.034*(1.-smoothstep(.31,.46,uv.x))*smoothstep(.25,.43,uv.y));
		p.x += .018*swing*smoothstep(.47,.92,uv.y);
	}else if(species==1){
		float wing = pow(abs(uv.x-.5)*2.,1.5);
		p.y += .047*swing*wing;
		p.x += (uv.x-.5)*(.12+.12*swing)*wing;
		p.x += .035*sin(phase+uv.y*4.)*smoothstep(.46,1.,uv.y);
	}else{
		// Each horizontal band has a separate wingbeat and flight path.
		float band = floor(uv.y*4.);
		float beat = sin(phase+band*2.);
		float axis = .48+.18*sin(band*3.);
		p.x += (uv.x-axis)*(.13+.13*beat);
		p.y += .035*beat*abs(uv.x-axis)+.017*sin(phase*.5+uv.x*8.);
	}
	if(any(lessThan(p,vec2(0.))) || any(greaterThanEqual(p,vec2(1.)))) discard;
	vec4 ink=texture(atlas,(tile+p)/grid);
	if(ink.a<.45) discard;
	ALBEDO=ink.rgb*tint.rgb;
}
