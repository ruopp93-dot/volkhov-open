shader_type spatial;
render_mode diffuse_burley,specular_disabled;
uniform sampler2D land : source_color, filter_linear_mipmap,repeat_disable;
#include "res://pbr31.gdshaderinc"
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D city_ao : filter_linear,repeat_disable;
varying vec2 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 vec3 zone=texture(land,UV).rgb;
 float river=smoothstep(.03,.13,(zone.b-zone.g)/max(.04,zone.b));
 float broad=texture(grain,world*.077).r;
 vec2 dx,dy;
 vec2 turf_uv=pbr_uv(world,10,dx,dy);
 vec4 turf=textureGrad(pbr_color,turf_uv,dx,dy);
 vec2 du,dv;
 vec2 yard_uv=pbr_uv(world,14,du,dv);
 float yard=smoothstep(.55,.78,broad);
 vec4 soil=textureGrad(pbr_color,yard_uv,du,dv);
 vec3 grass=mix(vec3(.115,.215,.143),vec3(.34,.394,.174),broad*.82);
 grass=mix(grass*(.36+1.55*turf.g),soil.rgb,yard);
 float wave=texture(grain,world*vec2(.13,2.1)+vec2(.022,.048)*TIME).r;
 vec3 water=mix(vec3(.05,.16,.25),vec3(.22,.38,.54),wave);
 float contact=texture(city_ao,UV).r;
 ALBEDO=mix(grass*(1.-contact*.67),water,river);
 AO=mix(mix(turf.a,soil.a,yard)*(1.-contact*.4),1.,river);
 EMISSION=river*vec3(.15,.16,.18)*smoothstep(.69,.85,wave);
 ROUGHNESS=1.-river*.72;
 float near_gain=(1.-river)*(1.-smoothstep(6.,20.,length(VERTEX)));
 if(near_gain>0.){
  vec3 data=mix(textureGrad(pbr_detail,turf_uv,dx,dy).rgb,textureGrad(pbr_detail,yard_uv,du,dv).rgb,yard);
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(data.x-.5,0.,.5-data.y)*near_gain);
  ROUGHNESS=mix(ROUGHNESS,data.b,near_gain);
 }
}
