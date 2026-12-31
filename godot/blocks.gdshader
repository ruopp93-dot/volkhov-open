shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D pavers : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D asphalt_detail : repeat_enable,filter_linear_mipmap;
uniform sampler2D pavers_detail : repeat_enable,filter_linear_mipmap;
uniform sampler2D city_ao : filter_linear,repeat_disable;
uniform float detail_range=25.;
uniform bool city=false;
uniform bool metal=false;

varying vec3 world_pos;
varying vec3 wn;
varying vec4 tint;
varying float unit_id;
varying vec2 window_xy;
varying vec3 road_local;
void vertex(){
 if(city && COLOR.a>.55 && COLOR.a<.69 && VERTEX.y>0.){VERTEX.z*=.015;}
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(mat3(MODEL_MATRIX)*NORMAL);
 if(city && COLOR.a>.55 && COLOR.a<.69 && abs(NORMAL.z)>.5){
  wn=normalize(wn+vec3(0.,length(MODEL_MATRIX[2].xyz)*.49/length(MODEL_MATRIX[1].xyz),0.));
 }
 window_xy=vec2(VERTEX.x+.5,.5-VERTEX.y);
 road_local=vec3(VERTEX.x*length(MODEL_MATRIX[0].xyz),VERTEX.z*length(MODEL_MATRIX[2].xyz),.5*length(MODEL_MATRIX[2].xyz));
 tint=COLOR;
 unit_id=fract(dot(mod(MODEL_MATRIX[3].xyz,19.),vec3(.513,.327,.651)));
}
void fragment(){
 vec3 p=world_pos;
 vec2 plane=abs(wn.y)>.5?p.xz:(abs(wn.x)>.5?p.zy:p.xy);
 vec2 tex=plane*(metal?1.8:.61);
 float grit=texture(grain,tex).r;
 float pores=texture(grain,tex*3.1).r;
 float rough=.64+.25*(pores-.5);
 vec3 base=tint.rgb*(.76+.32*grit+.18*pores);
 float scratch=0.;
 if(metal){
  scratch=smoothstep(.70,.82,texture(grain,plane*vec2(.65,19.)).r)*smoothstep(.42,.67,grit);
  base=mix(base,vec3(.69,.72,.74),scratch*.68);
  rough=.33+.18*pores+scratch*.26;
 }
 vec3 t=abs(wn.y)>.5?vec3(0.,0.,1.):vec3(0.,1.,0.);
 vec3 n=normalize(wn+((grit-.5)*t+(pores-.5)*cross(wn,t))*(metal?.16:.15));
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
 vec3 glow=vec3(0.);
 if(tint.a<.5){
  glow=tint.rgb*1.26;
  base*=.1;
 }
 if(!city && p.z < -20. && p.y>1. && p.y<4.2){
  float spot=length(vec2(mod(p.x+3.,6.)-3.,p.y-1.6));
  glow+=vec3(.79,.29,.066)*exp(-spot*1.1);
 }
 float iron_mask=0.;
 // Distances in street space keep the gutter and paving parallel to the street.
 if(city && tint.a>.495 && tint.a<.55 && wn.y>.6){
  bool paving=tint.a<.525;
  vec2 ground_uv=p.xz*(paving?.53:.36);
  vec3 albedo=paving?texture(pavers,ground_uv).rgb:texture(asphalt,ground_uv).rgb;
  float contact=texture(city_ao,(p.xz-vec2(300.,-650.))/6144.+.5).r;
  float near_view=1.-smoothstep(detail_range*.4,detail_range,length(VERTEX));
  float edge=road_local.z-abs(road_local.y);
  float aa=clamp(fwidth(edge),.002,.08);
  vec2 dx=dFdx(ground_uv),dy=dFdy(ground_uv);
  vec2 hatch=road_local.xy-vec2(0.,road_local.z*(unit_id>.5?.38:-.38));
  float radius=length(hatch);
  float blur=clamp(fwidth(radius),.002,.03);
  base=albedo*(paving?1.62:1.04)*(.87+.26*grit);
  if(!paving){
   float gutter=1.-smoothstep(.015,.25,edge+.07*(grit-.5));
   float lane=abs(abs(road_local.y)-road_local.z*.52);
   float wear=1.-smoothstep(.11,.29,abs(lane-.32));
   base*=1.-.39*gutter-.095*wear;
   base+=vec3(.034,.024,.013)*gutter*pores;
  }
  if(near_view>0.){
   vec3 detail=paving?textureGrad(pavers_detail,ground_uv,dx,dy).rgb:textureGrad(asphalt_detail,ground_uv,dx,dy).rgb;
   vec2 slope=(detail.xy-.5)*near_view*(paving?1.3:.68);
   NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,-slope.y));
   rough=mix(.9,detail.z,near_view);
   if(paving){
    vec2 grid=p.xz*vec2(2.7,5.4);
    grid.x+=.5*mod(floor(grid.y),2.);
    vec2 joint=abs(fract(grid)-.5);
    float seam=smoothstep(.45,.505,max(joint.x,joint.y));
    base*=1.-.58*seam*near_view*(1.-smoothstep(.012,.05,aa));
   }else if(tint.a<.535 && radius<.25){
    // Recessed rim and concentric cast-iron ribs. No extra transparent decal.
    float ring=abs(radius-.179);
    float lip=1.-smoothstep(.009,.009+blur,ring);
    float gap=1.-smoothstep(.006,.006+blur,abs(radius-.162));
    float rib=smoothstep(.15,.83,cos(radius*182.))*(1.-smoothstep(.005,.021,blur));
    float slot=1.-smoothstep(.008,.008+blur,length(vec2(abs(hatch.x)-.123,hatch.y*.44)));
    vec3 iron=vec3(.275,.246,.21)*(.6+grit*.35+lip*1.25+rib*.61-gap*.65-slot*.81);
    float amount=near_view*(1.-smoothstep(.196-blur,.196+blur,radius));
    base=mix(base,iron,amount);
    rough=mix(rough,.47,amount);
    iron_mask=amount*.14;
   }
  }
  base*=1.-.57*contact;
  AO=1.-.48*contact;
 }
 if(city && tint.a>.965 && tint.a<.985){
  float x=road_local.x;
  float joint=abs(fract(x*1.6)-.5);
  float lip=abs(road_local.y);
  float mask=1.-smoothstep(.012,.052,fwidth(x));
  float line=smoothstep(.465,.499,joint)*mask;
  float bevel=smoothstep(.166,.184,lip);
  base=vec3(.32,.294,.259)*(.65+.45*grit+.18*pores);
  base*=1.-.46*line-.24*bevel;
  if(wn.y>.6){
   float inset=1.-smoothstep(.065,.078,lip);
   base=mix(base,texture(pavers,p.xz*.53).rgb*1.48,inset);
  }
  rough=.91;
 }else if(city && tint.a>.855 && tint.a<.875){
  float fade=1.-smoothstep(5.,detail_range,length(VERTEX));
  float chip=smoothstep(.53,.71,grit*.45+pores*.55);
  base*=.91-.69*chip*fade;
  rough=.8;
 }
 if(city && tint.a>.7 && tint.a<.85){
  // BoxMesh packs six faces into its UV atlas. Pane coordinates must span one face.
  vec2 pane=window_xy;
  vec2 edge=abs(pane-.5);
  float near_view=1.-smoothstep(detail_range*.47,detail_range,length(VERTEX));
  float lit=step(.51,tint.r);
  float split=mix(.335,.5,step(.6,unit_id));
  float border=min(.5-edge.x,.5-edge.y);
  float dividers=min(abs(pane.x-split),abs(pane.y-.31));
  float frame=max(1.-smoothstep(.032,.06,border),1.-smoothstep(.011,.028,dividers));
  float shine=pow(1.-abs(dot(NORMAL,VIEW)),3.);
  vec3 sky=mix(vec3(.25,.39,.59),vec3(.047,.063,.098),smoothstep(.05,.87,pane.y+.17*VIEW.y));
  vec3 glass=sky*(.74+.66*shine+.33*unit_id);
  float lightness=.62;
  if(near_view>0. && abs(wn.y)<.2){
   // Ray from the glass into a small virtual room, in local window axes.
   vec3 ray=normalize(p-CAMERA_POSITION_WORLD);
   vec3 axes=vec3(dot(ray,vec3(wn.z,0.,-wn.x)),-ray.y,abs(dot(ray,wn)));
   vec3 dir=axes*vec3(1.,.72,.67);
   vec3 start=vec3(pane,0.);
   vec3 travel=(mix(start,1.-start,step(vec3(0.),dir)))/max(vec3(.0001),abs(dir));
   vec3 hit=start+dir*min(travel.z,min(travel.x,travel.y));
   float back=step(.999,hit.z);
   float ceiling=1.-step(.002,hit.y);
   float floor_plane=step(.998,hit.y);
   float cabinet=back*step(.61,hit.y)*step(.18,hit.x)*step(hit.x,.75);
   float picture=back*step(abs(hit.x-.52),.145)*step(abs(hit.y-.39),.105);
   float lamp=ceiling*(1.-smoothstep(.07,.18,length(hit.xz-vec2(.5,.53))));
   float room=.47+.31*back+.39*ceiling-.26*floor_plane-.39*cabinet-.22*picture+lamp*.65;
   float cloth=(1.-smoothstep(.065,.21,.5-edge.x))*(.54+.19*cos(pane.x*107.));
   float shade=unit_id>.7?mix(.38,1.,step(.42,pane.y)):1.;
   glass=mix(glass,glass*.72+room*vec3(.09,.083,.073)+cloth*vec3(.28,.22,.21),near_view);
   lightness=mix(lightness,(room+cloth*.36)*shade,near_view);
  }
  vec3 trim=mix(vec3(.18,.16,.15),vec3(.69,.66,.61),step(.017,border));
  base=mix(glass,trim,frame);
  vec3 bulb=mix(vec3(1.,.60,.285),vec3(1.,.865,.67),unit_id);
  float curtain=1.-.32*smoothstep(.29,.48,abs(pane.x-.5))*near_view;
  glow=(1.-frame)*mix(sky*.23,bulb*lightness*(.93+.47*unit_id)*curtain,lit);
  rough=mix(.18,.73,frame);
 }else if(city && tint.a>.88 && tint.a<.96 && abs(wn.y)<.2){
  vec2 brick=vec2(plane.x*2.26,plane.y*5.7);
  brick.x+=.5*mod(floor(brick.y),2.);
  vec2 seam=abs(fract(brick)-.5);
  base*=1.-.19*max(step(.47,seam.x),step(.44,seam.y))*(1.-smoothstep(8.,22.,length(VERTEX)));
 }
 ALBEDO=base*vec3(.74,.67,.61);
 METALLIC=metal?.58:iron_mask;
 ROUGHNESS=rough;
 EMISSION=glow;
}
