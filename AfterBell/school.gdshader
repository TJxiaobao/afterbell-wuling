shader_type spatial;
render_mode specular_schlick_ggx;
varying vec3 wp;
varying vec3 n;
uniform sampler2D floor_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D floor_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D floor_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wall_c : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wall_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wall_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_c : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D steel_c : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D steel_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D steel_r : repeat_enable, filter_linear_mipmap;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=mat3(MODEL_MATRIX)*NORMAL;
 TANGENT=abs(NORMAL.x)>.65?vec3(0,0,1):vec3(1,0,0);
 BINORMAL=cross(NORMAL,TANGENT);
}
void fragment(){
 vec2 p=abs(n.y)>.55?wp.xz:vec2(abs(n.x)>.5?wp.z:wp.x,-wp.y);
 vec3 base=pow(max(COLOR.rgb,vec3(.003)),vec3(2.18));
 float k=UV.x;
 ROUGHNESS=.76;
 if(k>.5&&k<1.5&&n.y<-.5){base=texture(wall_c,p*.25).rgb*.52;}else if(k<.5){
  float h=mod(wp.y+.001,4.);
  vec2 u=p*vec2(.237,.25);
  vec3 w=texture(wall_c,u).rgb;
  float peel=smoothstep(.17,.34,w.r);
  float drip=1.-smoothstep(.14,.37,texture(wall_c,u*vec2(2.,.42)).r);
  if(h<1.34){
   w*=vec3(.63,.84,.82);
   ROUGHNESS=.39+.31*texture(wall_r,u).r;
  } else {
   w*=.94-.36*drip*smoothstep(2.,4.,h);
   ROUGHNESS=texture(wall_r,u).r;
  }
  if(h>1.30&&h<1.355)w=vec3(.098,.034,.017);
  if(h<.13) w=vec3(.023,.048,.043);
  base=w*(.65+.35*smoothstep(.05,.63,h));
  NORMAL_MAP=texture(wall_n,u).rgb;
  NORMAL_MAP_DEPTH=.7;
 }else if(k<1.5){
  vec2 u=p*.57;
  base=texture(floor_c,u).rgb;
  if(abs(wp.z)<4.98&&abs(wp.x)<18.)base*=vec3(.42,.51,.44);
  float edge=abs(abs(wp.z)-5.44);
  if(edge<.062 && abs(wp.x)<21.)base*=.21;
  NORMAL_MAP=texture(floor_n,u).rgb;
  NORMAL_MAP_DEPTH=.28;
  float damp=1.-smoothstep(.1,.48,texture(wall_r,p*.39).r-.44);
  ROUGHNESS=clamp(texture(floor_r,u).r-.13*damp,.19,.85);
  base*=1.-.105*damp;
 }else if(k<2.5){
  vec2 u=p*vec2(.381,.53);
  base=mix(base,texture(wood_c,u).rgb,.81);
  NORMAL_MAP=texture(wood_n,u).rgb;
  NORMAL_MAP_DEPTH=.42;
  ROUGHNESS=texture(wood_r,u).r;
 }else if(k<3.5){
  base*=.63+texture(wall_c,p*.5).rrr*.74;
 }else if(k<4.5){
  base*=.42+texture(wall_c,p*.2).rrr;
  EMISSION=base*.003;ROUGHNESS=.15;
 }else if(k<5.5){
  EMISSION=base*UV.y*.22;
 }else{
  base*=texture(steel_c,p*.51).rgb*7.;
  METALLIC=.54;ROUGHNESS=texture(steel_r,p*.51).r;
  NORMAL_MAP=texture(steel_n,p*.51).rgb;
  NORMAL_MAP_DEPTH=.58;
 }
 ALBEDO=mix(base,vec3(dot(base,vec3(.25,.62,.13))),.18);
}
