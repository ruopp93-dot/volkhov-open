shader_type spatial;
render_mode world_vertex_coords,cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D leaves : filter_linear_mipmap,repeat_disable;
varying vec3 shade;
void vertex(){
 vec3 p=VERTEX;
 float h=p.y;
 float gust=sin(TIME*1.24+p.z*.72+p.x*.45)+.32*sin(TIME*3.1+p.y*2.);
 vec3 motion=vec3(.049,.005,.024)*gust*smoothstep(.9,4.4,h);
 VERTEX+=motion;
 float sky=smoothstep(1.7,5.3,h);
 shade=COLOR.rgb*mix(vec3(.39,.32,.28),vec3(1.13,1.08,.87),sky);
 shade*=.93+.18*sin(p.y*3.+p.x+p.z*.53);
}
void fragment(){
 vec4 t=texture(leaves,UV);
 if(t.a<.32)discard;
 ALBEDO=shade*(.31+t.g*.95);
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(0.,1.,0.)+n*.38);
 EMISSION=ALBEDO*.16;
}
