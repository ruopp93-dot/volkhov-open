shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_disabled;
uniform sampler2D leaves : filter_linear_mipmap,repeat_disable;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float detail_range=25.;
varying vec3 tint;
varying vec3 world;
varying float fade;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 tint=COLOR.rgb;
 float d=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
 fade=1.-smoothstep(detail_range*.58,detail_range,d);
 if(UV.x>1.5 && UV.x<2.5){
  VERTEX.y*=fade;
  VERTEX.x+=UV.y*fade*.036*sin(TIME*2.+world.x*1.7+world.z);
 }else if(UV.x<1.){
  VERTEX.x+=VERTEX.y*.018*sin(TIME*1.8+world.x+world.z*.8);
 }else if(UV.x>2.5 && UV.x<3.5){
  VERTEX*=fade;
 }
}
void fragment(){
 vec3 base=tint;
 if(UV.x<1.){
  vec4 leaf=texture(leaves,UV);
  if(leaf.a<.35)discard;
  base*=.43+.75*leaf.g;
 }else if(UV.x>3.5){
  float g=texture(grain,world.xz*.87+world.y*.51).r;
  base*=.42+.85*g;
 }
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(0.,1.,0.)+n*.39);
 ALBEDO=base;
 EMISSION=base*.105;
}
