shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Auxiliary cloth deformation driven by the existing hip/knee/ankle rig.
// All joint coordinates are in skirt mesh-local space (+Y up, +Z front).
uniform vec4 fabric_color : source_color = vec4(0.22353, 0.25098, 0.36471, 1.0);
uniform vec3 left_hip;
uniform vec3 left_knee;
uniform vec3 left_ankle;
uniform vec3 right_hip;
uniform vec3 right_knee;
uniform vec3 right_ankle;
uniform float pose_amount = 0.0;

// Support of the horizontal section of a capsule in direction n.
// Maximizes dot(n, center.xz) + sqrt(r*r - (y-center.y)^2)
// over the portion of the segment intersecting the slice.
float capsule_support(float y, vec2 n, vec3 a, vec3 b, float r) {
    vec3 v = b - a;
    float dy = v.y;
    float e = y - a.y;
    float start = dot(n, a.xz);
    float slope = dot(n, v.xz);
    if (abs(dy) < 0.000001) {
        if (abs(e) > r) { return -1000.0; }
        return start + max(0.0, slope) + sqrt(max(0.0, r*r-e*e));
    }
    float t1 = (e-r)/dy;
    float t2 = (e+r)/dy;
    float lo = max(0.0, min(t1,t2));
    float hi = min(1.0, max(t1,t2));
    if (lo > hi) { return -1000.0; }
    float critical = (e + slope * sign(dy) * r / sqrt(slope*slope+dy*dy))/dy;
    float t = clamp(critical,lo,hi);
    float h = e-dy*t;
    return start + slope*t + sqrt(max(0.0,r*r-h*h));
}

void vertex() {
    float radius = length(VERTEX.xz);
    if (pose_amount > 0.00001 && radius > 0.00001) {
        vec2 ray = VERTEX.xz / radius;
        vec3 lv = normalize(left_knee-left_hip);
        vec3 rv = normalize(right_knee-right_hip);
        vec3 la = left_hip-lv*0.025;
        vec3 lb = left_knee+lv*0.025;
        vec3 ra = right_hip-rv*0.025;
        vec3 rb = right_knee+rv*0.025;
        // Intersection of 24 supporting half-planes gives a conservative
        // convex envelope; the existing pleated surface is the minimum radius.
        float required_radius = 1000.0;
        for (int i = 0; i < 24; i++) {
            float angle = float(i)*TAU/24.0;
            vec2 n = vec2(cos(angle), sin(angle));
            float projection = dot(n, ray);
            if (projection > 0.00001) {
                float h = max(0.0, capsule_support(VERTEX.y,n,la,lb,0.124));
                h = max(h, capsule_support(VERTEX.y,n,ra,rb,0.124));
                h = max(h, capsule_support(VERTEX.y,n,left_knee,left_ankle,0.108));
                h = max(h, capsule_support(VERTEX.y,n,right_knee,right_ankle,0.108));
                required_radius = min(required_radius,h/projection);
            }
        }
        float pleat = 0.006*(0.5+0.5*cos(16.0*atan(ray.y,ray.x)));
        float target = max(radius, required_radius+pleat);
        float ratio = mix(radius,target,pose_amount)/radius;
        VERTEX.xz *= ratio;
        // Approximate normal correction for radial extension; keep original pleat shading.
        NORMAL = normalize(vec3(NORMAL.x/ratio,NORMAL.y,NORMAL.z/ratio));
    }
}
void fragment() {
    ALBEDO = fabric_color.rgb;
    ROUGHNESS = 0.83;
}
