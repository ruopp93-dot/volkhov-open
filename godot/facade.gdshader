shader_type spatial;
render_mode diffuse_lambert,specular_disabled;
varying vec3 tint;
varying float code;
varying vec2 face;
void vertex(){
 tint=COLOR.rgb;
 code=COLOR.a;
 face=VERTEX.xy;
}
void fragment(){
 vec3 c=tint;
 if(code<.15){
  EMISSION=c*1.35;
 }else if(code<.35){
  vec2 p=(face-vec2(-.055,0.))/.104;
  float r=length(p);
  float spokes=step(.73,cos(atan(p.y,p.x)*8.));
  c=mix(c,vec3(.11,.15,.19)+.13*spokes,1.-smoothstep(.88,.96,r));
  if(r<.19)c=vec3(.48);
 }else if(code<.55){
  c*=.81+.19*smoothstep(-.4,.4,face.y);
  c+=vec3(.05,.085,.12)*pow(1.-abs(dot(NORMAL,VIEW)),2.);
 }
 if(code>.6 && code<.75){
  float seam=abs(fract(face.x*24.)-.5);
  c*=.81+.19*smoothstep(.39,.47,seam);
 }
 ALBEDO=c;
 ROUGHNESS=.74;
}
