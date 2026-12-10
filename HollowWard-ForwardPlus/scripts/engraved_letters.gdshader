shader_type canvas_item;
void fragment(){
	float ridge=mod(floor(FRAGCOORD.y),5.);
	float finish=ridge<1. ? 1.22 : (ridge<2. ? .76 : 1.);
	COLOR.rgb*=finish;
}
