shader_type spatial;
render_mode diffuse_lambert,specular_disabled;
varying vec3 light;
varying vec3 local;
varying float glass;
void vertex(){
 float code=COLOR.a;
 local=VERTEX;
 glass=step(.66,code)*(1.-step(.7,code));
 if(code<.4 && INSTANCE_CUSTOM.a>0.){
  float side=sign(VERTEX.z);
  bool leg=code<.2;
  float pivot=leg?.8:1.31;
  float phase=INSTANCE_CUSTOM.a;
  float a=sin(phase)*side*(leg?.43:-.31);
  if((leg && code>.12) || (!leg && (code<.255 || code>.31))){
   float joint=leg?.45:1.045;
   float bend=leg?-.51*max(0.,side*cos(phase)):.22+.12*cos(phase)*side;
   VERTEX.xy=mat2(vec2(cos(bend),sin(bend)),vec2(-sin(bend),cos(bend)))*(VERTEX.xy-vec2(0.,joint))+vec2(0.,joint);
  }
  VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy-vec2(0.,pivot))+vec2(0.,pivot);
 }
 light=code>.7 && code<.9?COLOR.rgb*1.65:vec3(0.);
 if(code>.48 && code<.65 || code>.22 && code<.32)COLOR.rgb=INSTANCE_CUSTOM.rgb;
}
void fragment(){
 ALBEDO=COLOR.rgb;
 if(glass>.5){
  float pillar=1.-smoothstep(.021,.036,abs(local.x+.14));
  float side=step(.37,abs(local.z));
  float sky=clamp(.24+.54*(local.y-.54)+.35*reflect(-VIEW,NORMAL).y,.0,1.);
  ALBEDO=mix(vec3(.026,.05,.083),vec3(.29,.46,.64),sky);
  ALBEDO*=1.-.86*pillar*side;
 }
 EMISSION=light;
 ROUGHNESS=.62;
}
