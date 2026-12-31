uniform sampler2D pbr_color : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D pbr_detail : filter_linear_mipmap,repeat_disable;
uniform float pbr_scale[16];

// Two aligned padded atlases. Cap the footprint to prevent neighbouring
// tiles leaking in through small mip levels, especially at grazing angles.
vec2 pbr_uv(vec2 plane, int slot, out vec2 dx, out vec2 dy){
 vec2 uv=plane*pbr_scale[slot];
 vec2 origin=vec2(float(slot%4),float(slot/4));
 dx=clamp(dFdx(uv)*.234375,vec2(-.005),vec2(.005));
 dy=clamp(dFdy(uv)*.234375,vec2(-.005),vec2(.005));
 return origin*.25+.0078125+.234375*fract(uv);
}
