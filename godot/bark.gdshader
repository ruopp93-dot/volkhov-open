shader_type spatial;
render_mode diffuse_burley,specular_disabled;
uniform sampler2D wood : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grooves : repeat_enable,filter_linear_mipmap;
uniform float detail_range=25.;
varying vec3 local;
varying float side;
void vertex(){
 local=VERTEX;
 side=smoothstep(.42,.88,abs(NORMAL.x));
}
void fragment(){
 vec2 a=local.xy*vec2(1.34,-.88);
 vec2 b=local.zy*vec2(1.34,-.88);
 float depth=1.-smoothstep(detail_range*.48,detail_range,length(VERTEX));
 float damp=1.-smoothstep(.0,.56,local.y);
 vec3 bark=mix(texture(wood,a).rgb,texture(wood,b).rgb,side);
 vec2 dx=dFdx(a),dy=dFdy(a);
 vec2 ex=dFdx(b),ey=dFdy(b);
 if(depth>0.){
  vec2 slope=mix(textureGrad(grooves,a,dx,dy).rg,textureGrad(grooves,b,ex,ey).rg,side)-.5;
  vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
  NORMAL=normalize(NORMAL+depth*(cross(up,NORMAL)*slope.x+up*slope.y)*.86);
 }
 ALBEDO=mix(bark,bark*vec3(.52,.67,.39),damp)*vec3(.69,.58,.54);
 ROUGHNESS=.97;
}
