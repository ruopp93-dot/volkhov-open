shader_type canvas_item;
uniform sampler2D frame : hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float bloom=.68;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 c=textureLod(frame,uv,0.).rgb;
 vec3 a=textureLod(frame,uv,2.).rgb;
 vec3 b=textureLod(frame,uv,4.).rgb;
 vec3 d=textureLod(frame,uv,5.6).rgb;
 c+=bloom*(max(a-.73,vec3(0.))*.45+max(b-.52,vec3(0.))*.65+max(d-.44,vec3(0.))*.54);
 float l=dot(c,vec3(.24,.66,.10));
 c*=mix(vec3(.88,.965,1.055),vec3(1.066,1.013,.959),smoothstep(.16,.76,l));
 c+=vec3(.012,.019,.043)*(1.-smoothstep(.04,.31,l));
 // Preserve the tungsten pools while easing saturated highlights.
 vec3 shoulder=max(c-.69,vec3(0.));
 c=c-shoulder+shoulder/(1.+shoulder*1.78);
 c=mix(vec3(dot(c,vec3(.2126,.7152,.0722))),c,.95);
 c*=1.-.24*dot(uv-.5,uv-.5);
 COLOR=vec4(c,1.);
}
