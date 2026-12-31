shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
varying vec3 local;
varying vec3 glow;
varying float tag;
varying float wheel;
void vertex(){
 tag=COLOR.a;
 local=VERTEX;
 // Custom alpha packs drive lights, braking, turn direction and wheel phase.
 float data=INSTANCE_CUSTOM.a*16.;
 float flags=floor(data);
 float steering=step(6.5,flags);
 flags-=steering*6.;
 float turn=mod(max(flags-1.,0.),3.);
 float brake=step(4.,flags);
 float on=step(.5,flags);
 wheel=fract(data)*6.283185/.96;
 if(tag<.3 && VERTEX.x>0.){
  float steer=(turn>1.5?1.:(turn>.5?-1.:0.))*.21*steering;
  vec2 axle=vec2(.81,sign(local.z)*.513);
  mat2 rot=mat2(vec2(cos(steer),sin(steer)),vec2(-sin(steer),cos(steer)));
  VERTEX.xz=rot*(VERTEX.xz-axle)+axle;
  NORMAL.xz=rot*NORMAL.xz;
 }
 if(abs(tag-.55)<.02)COLOR.rgb=INSTANCE_CUSTOM.rgb;
 glow=vec3(0.);
 if(tag>.72 && tag<.88){
  float power=tag<.775?2.45:(tag<.825?.67+brake*2.7:0.);
  if(tag>.825){
   bool side=local.z>0.?turn>1.5:(turn>.5 && turn<1.5);
   power=side && fract(TIME*1.47)<.5?3.8:0.;
  }
  glow=COLOR.rgb*power*on;
  COLOR.rgb*=.39;
 }
}
void fragment(){
 vec3 base=COLOR.rgb;
 float rough=.64;
 float metal=.04;
 vec3 reflection=vec3(0.);
 if(tag>.5 && tag<.71){
  vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
  float skyline=smoothstep(-.12,.23,ray.y);
  vec3 sky=mix(vec3(.026,.034,.045),vec3(.17,.28,.46),skyline);
  float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
  if(tag>.65){
   float edge=abs(local.z)>.34?abs(local.x+.14):1.;
   float frame=1.-smoothstep(.019,.032,edge);
   base=mix(vec3(.028,.046,.069),sky,.41+.42*rim)*(1.-.78*frame);
   reflection=sky*(.13+.39*rim)*(1.-frame);
   rough=.19;
  }else{
   float side=smoothstep(.50,.54,abs(local.z));
   float seam=min(abs(local.x+.136),abs(abs(local.x+.09)-.607));
   float line=(1.-smoothstep(.002,.009,seam))*side*smoothstep(.218,.25,local.y);
   base*=smoothstep(.03,.49,local.y)*.48+.5;
   base*=1.-line*.65;
   reflection=sky*(.041+.26*rim);
   metal=.34;
   rough=.29;
  }
 }else if(tag>.23 && tag<.28){
  vec2 p=local.xy-vec2(sign(local.x)*.81,.216);
  float spoke=cos(7.*(atan(p.y,p.x)+wheel));
  base=mix(vec3(.025,.034,.043),vec3(.58,.63,.69),smoothstep(.11,.38,spoke));
  metal=.57;
  rough=.28;
 }
 ALBEDO=base;
 METALLIC=metal;
 ROUGHNESS=rough;
 EMISSION=glow+reflection;
}
