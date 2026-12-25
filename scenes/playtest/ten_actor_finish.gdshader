shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D pose_atlas : source_color,filter_nearest,repeat_disable;
uniform vec2 cell_origin;
uniform vec2 cell_size=vec2(128.0);
uniform vec2 heel=vec2(64.,83.);
uniform vec2 bbox_min;
uniform vec2 bbox_size;
uniform vec2 a;
uniform vec2 b;
uniform vec2 c;
uniform bool mirrored;
uniform bool flame=false;
uniform bool turtle_shell=false;
uniform vec2 flame_center;
uniform int move_id=0;
uniform float clock=0.;
uniform float strength=0.;
varying vec2 cell_pixel;
float seg(vec2 uv,vec2 p,vec2 q){vec2 dp=q-p;return length(uv-p-dp*clamp(dot(uv-p,dp)/max(.01,dot(dp,dp)),0.,1.));}
void vertex(){cell_pixel=vec2(VERTEX.x,-VERTEX.y)+heel;}
void fragment(){
    vec2 uv=cell_pixel;
    if(mirrored){uv.x=cell_size.x-uv.x;}
    vec2 pose_uv=uv;
    vec2 middle=bbox_min+bbox_size*.5;
    if(move_id==229){
        float angle=clock*.40, amt=clamp(strength,0.,1.);
        vec2 local=(uv-middle)/max(bbox_size,vec2(1.));
        local.y/=mix(1.,.73,amt);
        mat2 rot=mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)));
        uv=middle+mix(local,rot*local,amt)*bbox_size;
    }
    if(any(lessThan(uv,vec2(0.)))||any(greaterThanEqual(uv,cell_size))){discard;}
    vec4 ink=texture(pose_atlas,(cell_origin+floor(uv)+.5)/vec2(textureSize(pose_atlas,0)));
    // Shell bearers tuck in rather than somersault as a flat sticker. A single
    // vaulted carapace replaces the pose only during the real spin animation.
    bool shell_part=move_id==229 && turtle_shell && strength>0.01 &&
        fract(sin(dot(floor(pose_uv),vec2(53.93,17.41)))*231.79)<smoothstep(.12,.93,strength);
    if(ink.a*COLOR.a<.18 && !shell_part){discard;}
    float lum=dot(ink.rgb,vec3(.28,.54,.18)), radius=max(1.8,min(bbox_size.x,bbox_size.y)*.12);
    float dist=seg(uv,a,b), mask=0.;
    if(move_id==231){
        // The curved anatomical track follows hip, outside of the bend, then tip.
        dist=min(seg(uv,a,b),seg(uv,b,c));
        mask=1.-smoothstep(radius*.36,radius*1.12,dist);
        if(flame && distance(uv,flame_center)<bbox_size.y*.25 && (uv.y<=flame_center.y+3.8 || (ink.r>.74 && ink.g>.53 && ink.b<.17))){mask=0.;}
    } else if(move_id==442){
        vec2 q=(uv-a)/max(vec2(2.),bbox_size*vec2(.22,.16));
        mask=1.-smoothstep(.50,1.05,length(q));
    } else if(move_id==224){
        mask=1.-smoothstep(radius*.28,radius*.83,dist);
    }
    float band=.5+.5*cos((uv.x*.59-uv.y*.98)-clock*.43);
    vec3 metal=mix(vec3(.10,.22,.39),vec3(.64,.84,.96),clamp(.16+lum*.77+band*.25,0.,1.));
    metal=mix(metal,vec3(.92,.98,1.),pow(band,9.)*.86);
    if(move_id==224){metal=mix(vec3(.06,.31,.22),vec3(.85,1.,.65),clamp(.13+lum*.72+pow(band,4.)*.70,0.,1.));}
    // Leave authored dark outlines intact.
    vec3 output_color=mix(ink.rgb,metal,clamp(mask*strength*smoothstep(.013,.14,lum),0.,1.));
    if(shell_part){
        vec2 q=(pose_uv-middle-vec2(0.,bbox_size.y*.035))/max(vec2(2.),bbox_size*vec2(.455,.326));
        q=mat2(vec2(.99,.115),vec2(-.115,.99))*q;
        float rr=length(q); if(rr>1.){discard;}
        float az=atan(q.y,q.x)-clock*.32;
        float surf=sqrt(max(0.,1.-dot(q,q)));
        vec3 light=normalize(vec3(-.37,-.65,.94));
        float lam=clamp(dot(normalize(vec3(q.x,q.y,surf)),light),0.,1.);
        vec3 shadow=vec3(.24,.077,.033);
        vec3 body=mix(shadow,vec3(.81,.40,.14),floor(lam*4.)/4.);
        float hx=max(abs(cos(az)),max(abs(cos(az+1.0472)),abs(cos(az-1.0472))))*rr;
        float line=1.-smoothstep(.018,.054,abs(hx-.44));
        float join=1.-smoothstep(.018,.10,abs(sin(az*3.)))*1.;
        if(hx>.448 && rr<.78){body=mix(body,shadow,join*.94);}
        body=mix(body,shadow,line*.94);
        if(rr>.77){body=mix(vec3(.54,.36,.18),vec3(1.,.88,.60),lam);}
        if(rr>.91 && q.y>.0){body=mix(vec3(.22,.10,.055),vec3(.68,.39,.18),lam);}
        if(rr>.974){body=vec3(.04,.033,.028);}
        output_color=body;
    }
    ALBEDO=output_color*COLOR.rgb;
}
