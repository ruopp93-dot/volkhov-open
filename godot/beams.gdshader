shader_type spatial;
render_mode blend_add,unshaded,cull_back,depth_draw_never;
varying vec3 pos;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 lamp=NODE_POSITION_WORLD+vec3(0.,1.62,0.);
 vec3 dir=normalize(pos-CAMERA_POSITION_WORLD);
 float energy=0.;
 for(int i=0;i<16;i++){
  vec3 p=pos-lamp+dir*(float(i)+.5)*.22;
  float t=-p.y;
  float radius=.16+.55*t;
  float fade=1.-smoothstep(.02,max(.03,radius),length(p.xz));
  energy+=fade*step(0.,t)*step(t,3.2)/(1.+t*t);
 }
 ALBEDO=vec3(1.,.51,.13);
 ALPHA=min(.48,energy*.155);
}
