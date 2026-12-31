shader_type spatial;
render_mode cull_disabled, diffuse_burley,specular_schlick_ggx;
uniform sampler2D surfaces : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D relief : filter_linear_mipmap,repeat_disable;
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
 if(gate>=0. && gate<1. && world.y<2.55+1.25*sqrt(1.-gate*gate))discard;
 vec3 n=abs(norm);
 vec2 p=n.y>.62?world.xz:(n.x>n.z?world.zy:world.xy);
 vec2 uv=vec2(p.x,-p.y)*(tile<8.? .79:.32);
 vec2 a=vec2(mod(tile,4.),floor(tile*.25));
 vec2 atlas=(a+.012+.976*fract(uv))*.25;
 vec2 dx=dFdx(uv)*.244,dy=dFdy(uv)*.244;
 vec3 tex=textureGrad(surfaces,atlas,dx,dy).rgb;
 vec3 tint=tile>11.5?base:base*(.23+1.09*tex);
 if(n.y<.35 && tile<3.5){
  float along=dot(world.xz,normalize(vec2(norm.z,-norm.x)));
  float closeup=1.-smoothstep(20.,50.,length(VERTEX));
  float foundation=1.-smoothstep(.39,.42,world.y);
  tint=mix(tint,vec3(.24,.23,.22)*(.56+tex.r),foundation);
  AO=.58+.42*smoothstep(.0,.85,world.y);
  tint*=.65+.35*smoothstep(.0,.68,world.y);
  if(tile>1.5 && tile<2.5){
   vec2 panel=vec2(along/2.08,(world.y-.4)/1.59);
   vec2 seam=abs(fract(panel)-.5);
   float line=smoothstep(.482,.498,max(seam.x,seam.y));
   float patch=fract(dot(floor(panel),vec2(.337,.17)));
   tint*=.91+.14*patch-.43*line*closeup;
  }else if(tile<.5){
   vec2 bond=vec2(along*4.9,world.y*10.8);
   bond.x+=mod(floor(bond.y),2.)*.5;
   vec2 joint=abs(fract(bond)-.5);
   tint=mix(tint,vec3(.66,.53,.42),.46*closeup*smoothstep(.43,.48,max(joint.x,joint.y)));
  }
  tint*=1.-.18*closeup*smoothstep(.53,.73,tex.r)*exp(-world.y*.46);
 }
 ALBEDO=tint*vec3(.76,.7,.65);
 if(!FRONT_FACING) NORMAL=-NORMAL;
 ROUGHNESS=.85;
 float gain=1.-smoothstep(detail_range*.36,detail_range,length(VERTEX));
 if(gain>0. && tile<11.5){
  vec3 data=textureGrad(relief,atlas,dx,dy).rgb;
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
