shader_type sky;
// Three cloud layers adapted from krzmig/godot-simple-sky-project (MIT).
uniform sampler2D clouds : repeat_enable,filter_linear_mipmap;
void sky(){
 float h=max(EYEDIR.y,0.);
 vec2 uv=EYEDIR.xz/(h+.096)*vec2(.078,.106);
 float f=texture(clouds,uv).r*.56+texture(clouds,uv*2.08+.21).r*.29+texture(clouds,uv*4.3-.15).r*.15;
 float cloud=smoothstep(.486,.635,f)*smoothstep(.0,.13,h);
 float west=max(0.,dot(EYEDIR,normalize(vec3(-.616,.075,.788))));
 float ember=pow(west,5.);
 vec3 horizon=mix(vec3(.64,.53,.535),vec3(1.,.546,.235),ember);
 vec3 dusk=mix(vec3(.26,.345,.55),vec3(.746,.396,.32),ember);
 vec3 base=mix(horizon,dusk,smoothstep(.0,.23,h));
 base=mix(base,vec3(.048,.108,.264),smoothstep(.08,.64,h));
 vec3 vapor=mix(vec3(.42,.456,.624),vec3(.92,.57,.45),ember);
 vapor*=1.-.52*smoothstep(.54,.72,f);
 vec3 rim=vec3(.97,.48,.21)*ember*(1.-smoothstep(.49,.57,f));
 COLOR=mix(base,vapor+rim,cloud)+vec3(.41,.226,.083)*pow(west,78.)*(1.-cloud);
}
