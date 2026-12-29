shader_type canvas_item;
uniform sampler2D frame : hint_screen_texture,filter_linear,repeat_disable;
uniform float burn=0.;
uniform float tear=0.;
uniform float fear=0.;
uniform float blood=0.;
uniform float flash=0.;
uniform float menu=0.;
uniform float blink=0.;
uniform float slit=0.;
uniform float ghost=0.;
float grain(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));}
void fragment(){
 vec2 q=SCREEN_UV-.5;
 float r=length(q*vec2(1.,1.15));
 float v=smoothstep(.19,.85,r);
 float g=grain(FRAGCOORD.xy+mod(floor(TIME*19.),42.));
 vec2 shift=(.0007+fear*.013)*q*v;
 vec3 c=texture(frame,SCREEN_UV).rgb;
 c.r=texture(frame,SCREEN_UV+shift).r;
 c.b=texture(frame,SCREEN_UV-shift).b;
 c=mix(c,c*vec3(1.13,.79,.7)+vec3(.035,0.,0.),ghost);
 c*=1.-v*.54;
 c+=vec3(.24,.013,.007)*fear*v;
 c*=1.-.81*menu*(1.-smoothstep(.045,.58,SCREEN_UV.x));
 c=mix(c,vec3(.006,.01,.01),blink*.97);
 if(slit>.5){
  float t=abs(fract((q.y+.009*q.x)*9.)-.5);
  float u=smoothstep(.17,.199,t);
  float edge=smoothstep(.34,.397,abs(q.x));
  c=mix(c,vec3(.026,.032,.025)+.041*max(0.,1.-abs(t-.213)*19.),max(u,edge));
 }
 float luma=dot(c,vec3(.299,.587,.114));
 float shadow=1.-smoothstep(.06,.59,luma);
 float dither=grain(FRAGCOORD.yx*vec2(.71,1.93))-.5;
 c+=(g-.5)*(.017+.028*shadow)+shadow*dither*vec3(.012,.014,.023);
 float a=atan(q.y,q.x);
 float vein=sin(52.*a+6.*sin(18.*r+a*10.)+1.2*sin(r*77.));
 float web=1.-smoothstep(.0,.17,abs(vein));
 c=mix(c,vec3(.38,.014,.008),blood*(.83+.15*sin(TIME*17.))*smoothstep(.31,.69,r)*(.43+.57*web));
 if(tear>0.){
  float line=grain(vec2(floor(FRAGCOORD.y*.15),floor(TIME*43.)));
  float band=smoothstep(.81,.99,line);
  vec3 bleed=texture(frame,SCREEN_UV+vec2(.19*(line-.5),0.)).rgb;
  c=mix(c,vec3(.014)+bleed*.09+g*band*vec3(.44,.48,.48),tear);
 }
 if(burn>0.) {
  vec2 z=(SCREEN_UV-vec2(.735,.76))*vec2(1.6,1.);
  float ring=1.-smoothstep(.002,.043,abs(length(z)-(.94-burn)*1.35));
  c+=vec3(1.,.31,.038)*(.67*ring+.46*exp(-8.*length(z)))*smoothstep(0.,.4,burn);
 }
 COLOR=vec4(mix(c,vec3(1.,.973,.91),clamp(flash,0.,1.)),1.);
}
