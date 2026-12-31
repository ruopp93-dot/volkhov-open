shader_type spatial;
render_mode diffuse_burley,specular_disabled;
uniform sampler2D land : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D grass_tex : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D city_ao : filter_linear,repeat_disable;
varying vec2 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 vec3 zone=texture(land,UV).rgb;
 float river=smoothstep(.03,.13,(zone.b-zone.g)/max(.04,zone.b));
 float broad=texture(grain,world*.077).r;
 float blades=texture(grass_tex,world*.32).g;
 vec3 grass=mix(vec3(.115,.215,.143),vec3(.34,.394,.174),broad*.82);
 grass*=.36+1.55*blades;
 float wave=texture(grain,world*vec2(.13,2.1)+vec2(.022,.048)*TIME).r;
 vec3 water=mix(vec3(.05,.16,.25),vec3(.22,.38,.54),wave);
 float contact=texture(city_ao,UV).r;
 ALBEDO=mix(grass*(1.-contact*.67),water,river);
 AO=1.-contact*.4;
 EMISSION=river*vec3(.15,.16,.18)*smoothstep(.69,.85,wave);
 ROUGHNESS=1.-river*.72;
}
