// "droopy" screen for the la la part of Thriller Gen: slow wobbly sway, a sag that gets
// stronger lower down, a gentle breathing zoom and a little double vision.
// uAmount: 0 = normal, 1 = full effect.
#pragma header

uniform float iTime;
uniform float uAmount;

void main()
{
    vec2 uv = openfl_TextureCoordv;
    float t = iTime;
    float a = uAmount;

    // breathing zoom
    uv = (uv - 0.5) * (1.0 - 0.035 * a * (0.5 + 0.5 * sin(t * 0.8))) + 0.5;

    // slow sway left and right, different at each height
    uv.x += (sin(uv.y * 5.0 + t * 1.2) * 0.020 + sin(uv.y * 11.0 - t * 1.9) * 0.007) * a;

    // droop: the picture sags downwards, more towards the bottom
    uv.y -= sin(uv.x * 3.5 + t * 0.9) * 0.030 * uv.y * a;

    vec4 col = flixel_texture2D(bitmap, uv);

    // double vision (a faint copy drifting to the side)
    vec4 ghost = flixel_texture2D(bitmap, uv + vec2(0.010 * sin(t * 1.4), 0.006 * cos(t * 1.1)) * a);
    gl_FragColor = mix(col, ghost, 0.35 * a);
}
