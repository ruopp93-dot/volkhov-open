shader_type canvas_item;
uniform sampler2D city : source_color,filter_linear;
uniform sampler2D street : source_color,filter_linear;
uniform sampler2D glyphs : filter_linear;
uniform vec2 center;
uniform float zoom;
uniform vec2 hero;
uniform vec2 screen;
float noise(vec2 p){
 vec3 q=fract(p.xyx*.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
void fragment(){
 vec2 pos=center+(UV-.5)*screen/zoom;
 vec2 overview=(pos-2048.)/vec2(16384.,12288.)+.5;
 vec3 m=texture(city,overview).rgb;
 float inside=min(min(pos.x,pos.y),min(4096.-pos.x,4096.-pos.y));
 float blend=smoothstep(.15,.55,zoom)*smoothstep(0.,120.,inside);
 vec3 base_color=mix(m,texture(street,pos/4096.).rgb,blend);
 float closeup=smoothstep(1.15,3.8,zoom);
 vec2 cell=vec2(.55,.88);
 vec2 block=floor(pos/cell);
 vec2 p=(block+.5)*cell;
 vec3 col=texture(street,p/4096.).rgb;
 float r=noise(block);
 if(col.b>col.r*2.7 && col.b>col.g*1.35){
 float wave=sin(p.y*1.6+sin(p.x*.31+TIME)+TIME*1.8);
 col+=vec3(.11,.18,.21)*pow(max(wave,0.),6.)*r;
 }
 col*=.83+.58*r;
 col+=vec3(.39,.21,.066)*exp(-length((p-hero)*vec2(.72,1.))*.14);
 float lum=dot(col,vec3(.32,.54,.14));
 float index=clamp(floor(lum*19.+r*3.+1.),1.,15.);
 vec2 uv=fract(pos/cell);
 float glyph=texture(glyphs,vec2((index+uv.x)/16.,uv.y)).r;
 vec3 art=col*(.18+glyph*1.65)+vec3(.012,.012,.026);
 vec3 result=mix(base_color,art,closeup);
 result*=1.-.56*dot(UV-.5,UV-.5);
 COLOR=vec4(result,1.);
}
