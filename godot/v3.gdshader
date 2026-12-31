shader_type spatial;
render_mode cull_disabled, diffuse_burley,specular_schlick_ggx;
#include "res://pbr31.gdshaderinc"
uniform vec2 gate_y;
uniform float detail_range=25.;
varying vec3 world;
varying vec3 norm;
varying vec3 base;
varying float tile;
void vertex(){
 world=VERTEX;
 norm=NORMAL;
 tile=UV.x;
 float rgb=UV.y;
 base=mod(floor(rgb/vec3(65536.,256.,1.)),256.)/255.;
}
void fragment(){
 // Clear the ground-level passage only beneath each gateway arch.
 float gate=-1.;
 if(world.z> -112. && world.z< -95.)gate=abs(world.x+14.9)/2.3;
 if(world.z> -191. && world.z< -174.)gate=abs(world.x+2.95)/2.45;
 if(gate>=0. && gate<1. && world.y<(world.z > -140.? gate_y.x:gate_y.y)+2.55+1.25*sqrt(1.-gate*gate))discard;
 vec3 n=abs(norm);
 vec2 p=n.y>.62?world.xz:(n.x>n.z?world.zy:world.xy);
 // V3 scales Y by .53 while XZ use Mercator at .33669 (tools/v3_pack.py).
 if(n.y<=.62){p.y*=.33669019/.53;}
 vec2 dx,dy;
 vec2 atlas=pbr_uv(vec2(p.x,-p.y),clamp(int(tile+.5),0,11),dx,dy);
 vec4 finish=textureGrad(pbr_color,atlas,dx,dy);
 vec3 tex=finish.rgb;
 AO=tile>11.5?1.:finish.a;
 vec3 tint=tile>11.5?base:base*(.23+1.09*tex);
 if(n.y<.35 && tile<3.5){
  float along=dot(world.xz,normalize(vec2(norm.z,-norm.x)));
  float closeup=1.-smoothstep(20.,50.,length(VERTEX));
  float foundation=1.-smoothstep(.39,.42,world.y);
  tint=mix(tint,vec3(.24,.23,.22)*(.56+tex.r),foundation);
  AO=finish.a*(.58+.42*smoothstep(.0,.85,world.y));
  tint*=.65+.35*smoothstep(.0,.68,world.y);
  if(tile>1.5 && tile<2.5){
   vec2 panel=vec2(along/2.08,(world.y-.4)/1.59);
   vec2 seam=abs(fract(panel)-.5);
   float line=smoothstep(.482,.498,max(seam.x,seam.y));
   float patch=fract(dot(floor(panel),vec2(.337,.17)));
   tint*=.91+.14*patch-.43*line*closeup;
  }
  tint*=1.-.18*closeup*smoothstep(.53,.73,tex.r)*exp(-world.y*.46);
 }
 ALBEDO=tint*vec3(.76,.7,.65);
 if(!FRONT_FACING) NORMAL=-NORMAL;
 ROUGHNESS=.85;
 float gain=1.-smoothstep(detail_range*.36,detail_range,length(VERTEX));
 if(gain>0. && tile<11.5){
  vec4 data=textureGrad(pbr_detail,atlas,dx,dy);
  METALLIC=data.a;
  vec2 xy=(data.rg-.5)*gain;
  vec3 d=n.y>.62?vec3(xy.x,0.,-xy.y):(n.x>n.z?vec3(0.,-xy.y,xy.x):vec3(xy.x,-xy.y,0.));
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*d);
  ROUGHNESS=mix(.85,clamp(data.b,.22,1.),gain);
 }
 if(base.r>.95 && base.b<.32){
  METALLIC=.72;
  EMISSION=base*.23;
  ROUGHNESS=.4;
 }
}
